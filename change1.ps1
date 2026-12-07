<#
 change37.ps1 - Housefull : Player Level + XP + Level rewards (Progression module 1)
 Project folder se run karo (change36 ke baad):
   .\change37.ps1            (dobara chalane par kuch nahi badalta)
   .\change37.ps1 -Force     (naye files ko dobara likhne ke liye, agar aap ne unme apni tuning ki ho to wo mit jayegi)

 Kya aata hai:
   1. src/shared/Levels.luau                 XP curve, XP sources, level inaam, coin bonus (yahin tune karo)
   2. src/server/Services/LevelService.luau  XP (Job/Buy/Place/Coin), level-up, inaam claim, +0.5% coin bonus har level par. Server hi sab decide karta hai.
   3. src/client/LevelUI.luau                "Lv N" chip (top-left) + Player Level panel + level-up banner. Menu bar me naya button nahi.
   4. Main.server / Main.client / MenuBar    naye module ko start karne ki lines (MenuBar me sirf panel, button nahi)
   5. Config version 0.37.0, docs/GAME_DESIGN.md roadmap, docs/PROGRESSION_PLAN.md (poora aage ka plan)

 Level rebirth par reset nahi hota. Purane players ko house level + rebirth ke hisaab se shuruati level milta hai (backpay nahi).
 Testing: Studio me ek job karo (+20 XP), level 2 par chip ke upar laal dot aayega, chip dabao, Claim dabao.
#>
param([switch]$Force)

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

foreach ($need in 'src/shared/Config.luau','src/shared/Unlocks.luau','src/server/Main.server.luau','src/client/Main.client.luau','src/client/MenuBar.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Script Housefull project folder se chalao (change36 ke baad)."
        return
    }
}

function Normalize([string]$s) { return $s.Replace("`r`n", "`n") }

# Naya file likhta hai. Pehle se maujood aur same ho to kuch nahi. Alag ho (aap ne badla ho) to chhorta hai, -Force se likhta hai.
function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    if ((Test-Path $full) -and -not $Force) {
        $old = Normalize ([System.IO.File]::ReadAllText($full))
        if ($old -ceq $new) { Info "Already up to date: $RelPath"; return }
        Warn "$RelPath pehle se hai aur alag hai (aap ne badla hoga). Rakha. Naya likhne ke liye -Force lagao."
        return
    }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

# Ek file me kai (old -> new) badlaav. Har badlaav ke liye:
#   - agar $Done (nishani) pehle se file me hai -> skip (idempotent)
#   - agar old ek hi baar nahi mila -> WARN (file badal chuki hogi)
function Patch-ProjectFile([string]$RelPath, $Edits) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = (Normalize ([System.IO.File]::ReadAllText($full)))
    $changed = $false
    foreach ($e in $Edits) {
        $old = Normalize $e.Old
        $new = Normalize $e.New
        if ($text.Contains((Normalize $e.Done))) { continue }
        $first = $text.IndexOf($old)
        if ($first -lt 0) { Warn "[$RelPath] anchor nahi mila (skip): $($e.Label)"; continue }
        if ($text.IndexOf($old, $first + 1) -ge 0) { Warn "[$RelPath] anchor kai baar mila (skip): $($e.Label)"; continue }
        $text = $text.Substring(0, $first) + $new + $text.Substring($first + $old.Length)
        $changed = $true
    }
    if ($changed) {
        [System.IO.File]::WriteAllText($full, $text, $Utf8NoBom)
        Ok "Patched: $RelPath"
    } else {
        Info "Already up to date: $RelPath"
    }
}

# Pehle check: change36 chal chuka hai?
$ul = [System.IO.File]::ReadAllText((Join-Path $Root 'src/shared/Unlocks.luau'))
if (-not $ul.Contains('Id = "Fusion"')) {
    Warn "change36 pehle chalao (Fusion unlock nahi mila). Ab ruk raha hoon."
    return
}

Info "Step 1/5: shared + server files (Levels.luau, LevelService.luau)"
$f_levels = @'
--!nonstrict
-- Levels (change37): Player Level + XP. Shared; SERVER XP aur inaam deta hai, client sirf dikhata hai.
-- Level kabhi rebirth par reset nahi hota (permanent). Har level ka inaam ek baar claim hota hai.
-- Level ka asli faida: har level par coin multiplier me +0.5% (ADD hota hai, multiply nahi) + coins/gems inaam.

local Levels = {}

Levels.MaxLevel = 50
Levels.CoinBonusPerLevel = 0.005 -- Level 50 par +24.5%

-- XP kis kaam par kitna milta hai (QuestEvents ke kinds). Order = UI me dikhane ka order.
Levels.XP = { Job = 20, Buy = 6, Place = 4, Coin = 1 }
Levels.XPOrder = { "Job", "Buy", "Place", "Coin" }

function Levels.Clamp(level: any): number
	return math.clamp(math.floor(tonumber(level) or 1), 1, Levels.MaxLevel)
end

-- Level `level` se `level + 1` tak jane ke liye kitna XP (max level par 0)
function Levels.XpFor(level: any): number
	local lv = Levels.Clamp(level)
	if lv >= Levels.MaxLevel then
		return 0
	end
	return math.max(50, math.floor(50 * 1.1 ^ (lv - 1) / 5 + 0.5) * 5)
end

-- Is level tak pohnchne par coin multiplier me kitna add hota hai
function Levels.CoinBonus(level: any): number
	return (Levels.Clamp(level) - 1) * Levels.CoinBonusPerLevel
end

-- Level `level` par pohnchne ka inaam. Level 1 muft hai (koi inaam nahi). Coins raw (multiplier nahi lagta).
function Levels.Reward(level: any)
	local lv = Levels.Clamp(level)
	if lv < 2 then
		return { Coins = 0, Gems = 0 }
	end
	local gems = 0
	if lv % 5 == 0 then
		gems = 5 + (lv // 10) * 5
	end
	return { Coins = 100 * lv, Gems = gems }
end

return Levels
'@
Write-ProjectFile 'src/shared/Levels.luau' $f_levels

$f_levelservice = @'
--!nonstrict
-- LevelService (change37): Player Level + XP. Data: data.Level = { Lv, XP, Claimed } (Claimed = sab se bada claim kiya hua level).
-- XP QuestEvents se aata hai (Job / Buy / Place / Coin). Level-up par inaam "Claim" se milta hai (ek baar, server check karta hai).
-- Level ka asli faida: coin multiplier me +0.5% har level (DataService.GetMultiplier me ADD hota hai).
-- Replicate: Player attributes PlayerLevel / PlayerXP / PlayerClaimed (client UI inhi se chalti hai).
-- Level rebirth par reset nahi hota. Purane players ko house level + rebirth ke hisaab se shuruati level milta hai (backpay nahi).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Shared.Levels)
local Progression = require(ReplicatedStorage.Shared.Progression)
local QuestEvents = require(script.Parent.QuestEvents)

local LevelService = {}

local DataService
local remotes
local lastClaim = {} -- [Player] = os.clock() (spam guard)

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

-- Purane player (kuch bana chuka hai) ko shuruati level
local function startingLevel(data): number
	local house = math.clamp(math.floor(tonumber(data.HouseLevel) or 1), 1, #Progression.Levels)
	local rebirths = math.max(0, math.floor(tonumber(data.Rebirths) or 0))
	local placed = type(data.Placed) == "table" and next(data.Placed) ~= nil
	local owned = type(data.Inventory) == "table" and next(data.Inventory) ~= nil
	if house > 1 or rebirths > 0 or placed or owned then
		return math.clamp(1 + (house - 1) * 3 + rebirths * 5 + (placed and 1 or 0), 1, 25)
	end
	return 1
end

-- Data ko hamesha safe shape me rakhta hai
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local fresh = type(data.Level) ~= "table"
	if fresh then
		data.Level = {}
	end
	local r = data.Level
	if fresh then
		r.Lv = startingLevel(data)
		r.XP = 0
		r.Claimed = r.Lv -- purane players ko backpay nahi
	end
	r.Lv = Levels.Clamp(r.Lv)
	local xp = tonumber(r.XP) or 0
	if xp ~= xp or xp < 0 or xp == math.huge then
		xp = 0
	end
	r.XP = math.floor(xp)
	r.Claimed = math.clamp(math.floor(tonumber(r.Claimed) or 1), 1, r.Lv)
	if r.Lv >= Levels.MaxLevel then
		r.XP = 0
	end
	return r, data
end

local function setAttributes(player: Player, r)
	player:SetAttribute("PlayerLevel", r.Lv)
	player:SetAttribute("PlayerXP", r.XP)
	player:SetAttribute("PlayerClaimed", r.Claimed)
end

function LevelService.GetLevel(player: Player): number
	local data = DataService.GetData(player)
	local r = data and data.Level
	return type(r) == "table" and Levels.Clamp(r.Lv) or 1
end

local function addXp(player: Player, amount: number)
	local r = record(player)
	if not r or r.Lv >= Levels.MaxLevel or amount <= 0 then
		return
	end
	r.XP += amount
	local gained = 0
	while r.Lv < Levels.MaxLevel do
		local need = Levels.XpFor(r.Lv)
		if r.XP < need then
			break
		end
		r.XP -= need
		r.Lv += 1
		gained += 1
	end
	if r.Lv >= Levels.MaxLevel then
		r.XP = 0
	end
	setAttributes(player, r)

	if gained > 0 then
		remotes.LevelUp:FireClient(player, r.Lv, gained)
		notify(player, `Level up! You are now level {r.Lv}. Coin bonus +{math.floor(Levels.CoinBonus(r.Lv) * 1000 + 0.5) / 10}%`)
		task.spawn(DataService.Save, player)
	end
end

-- Jama hue sab level inaam ek saath
local function claim(player: Player)
	local r = record(player)
	if not r then
		return
	end
	if r.Claimed >= r.Lv then
		notify(player, "No level rewards waiting. Keep playing to level up!")
		return
	end
	local coins, gems, count = 0, 0, 0
	for level = r.Claimed + 1, r.Lv do
		local reward = Levels.Reward(level)
		coins += reward.Coins
		gems += reward.Gems
		count += 1
	end
	r.Claimed = r.Lv -- pehle mark karo, phir do (double claim nahi)
	setAttributes(player, r)

	if coins > 0 then
		DataService.AddCoins(player, coins, true) -- raw: multiplier nahi lagta
	end
	if gems > 0 then
		DataService.AddGems(player, gems)
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if coins > 0 and root and remotes:FindFirstChild("CoinCollected") then
		remotes.CoinCollected:FireClient(player, coins, root.Position)
	end
	local text = `Level rewards claimed ({count}): +{coins} coins`
	if gems > 0 then
		text ..= ` and +{gems} gems`
	end
	notify(player, text)
	task.spawn(DataService.Save, player) -- turant save, crash par dobara claim na ho
end

function LevelService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "LevelUp", "LevelClaim" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.LevelClaim.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if lastClaim[player] and now - lastClaim[player] < 0.5 then
			return
		end
		lastClaim[player] = now
		claim(player)
	end)

	-- Level ka coin bonus: multiplier me ADD (x1 + passes + boost + pet + upgrade + level)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local value = baseMultiplier(player)
		local data = DataService.GetData(player)
		local r = data and data.Level
		if type(r) == "table" then
			value += Levels.CoinBonus(r.Lv)
		end
		return value
	end

	QuestEvents.Event:Connect(function(player, kind, amount)
		if type(kind) ~= "string" then
			return
		end
		local per = Levels.XP[kind]
		if not per then
			return
		end
		local n = math.clamp(math.floor(tonumber(amount) or 1), 0, 100)
		if n > 0 then
			addXp(player, per * n)
		end
	end)

	DataService.OnLoaded(function(player)
		local r = record(player)
		if r then
			setAttributes(player, r)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
end

return LevelService
'@
Write-ProjectFile 'src/server/Services/LevelService.luau' $f_levelservice

Info "Step 2/5: client file (LevelUI.luau)"
$f_levelui = @'
--!nonstrict
-- LevelUI (change37): chhota "Lv N" chip (top-left) + Player Level panel + level-up banner.
-- Chip par click = panel khulta hai. Menu bar me alag button nahi (screen saaf rahe), lekin panel "ek waqt me ek panel" rule me aata hai.
-- Sab kuch Player attributes (PlayerLevel / PlayerXP / PlayerClaimed) se; inaam server deta hai (LevelClaim remote).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Levels = require(ReplicatedStorage.Shared.Levels)

local LevelUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local PANEL = Color3.fromRGB(24, 26, 34)
local ROW = Color3.fromRGB(42, 45, 56)
local MUTED = Color3.fromRGB(170, 175, 190)

local ROWS = 6

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.Parent = parent
	return l
end

local function rewardText(level: number): string
	local reward = Levels.Reward(level)
	local text = `+{reward.Coins} coins`
	if reward.Gems > 0 then
		text ..= `  +{reward.Gems} gems`
	end
	return text
end

function LevelUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local levelUpRemote = remotes:WaitForChild("LevelUp")
	local claimRemote = remotes:WaitForChild("LevelClaim")

	-- MenuBar is gui ko naam se dhoondta hai: direct child TextButton nahi hona chahiye (warna bar me chala jata)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullLevel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Chip -----------------------------------------------------------------
	local chip = Instance.new("Frame")
	chip.Name = "LevelChip"
	chip.Position = UDim2.fromOffset(12, 60)
	chip.Size = UDim2.fromOffset(170, 34)
	chip.BackgroundColor3 = PANEL
	chip.Parent = gui
	corner(chip, 8)

	local chipLevel = label(chip, "Lv 1", 15, GOLD)
	chipLevel.Position = UDim2.fromOffset(8, 0)
	chipLevel.Size = UDim2.new(0, 52, 1, 0)
	chipLevel.TextXAlignment = Enum.TextXAlignment.Left

	local chipBack = Instance.new("Frame")
	chipBack.Position = UDim2.new(0, 60, 0.5, -5)
	chipBack.Size = UDim2.new(1, -70, 0, 10)
	chipBack.BackgroundColor3 = ROW
	chipBack.Parent = chip
	corner(chipBack, 5)

	local chipFill = Instance.new("Frame")
	chipFill.Size = UDim2.fromScale(0, 1)
	chipFill.BackgroundColor3 = GOLD
	chipFill.Parent = chipBack
	corner(chipFill, 5)

	local chipButton = Instance.new("TextButton")
	chipButton.Name = "ChipButton"
	chipButton.BackgroundTransparency = 1
	chipButton.Size = UDim2.fromScale(1, 1)
	chipButton.Text = ""
	chipButton.Parent = chip

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -2, 0, 2)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromRGB(230, 50, 50)
	dot.Visible = false
	dot.ZIndex = 2
	dot.Parent = chip
	corner(dot, 7)

	-- Panel ----------------------------------------------------------------
	local panel = Instance.new("Frame")
	panel.Name = "LevelPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, 470)
	panel.BackgroundColor3 = PANEL
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Player Level", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 30)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(30, 30)
	close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 16
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = panel
	corner(close, 8)

	local levelBig = label(panel, "Level 1", 28, GOLD)
	levelBig.Position = UDim2.fromOffset(16, 46)
	levelBig.Size = UDim2.new(1, -32, 0, 34)
	levelBig.TextXAlignment = Enum.TextXAlignment.Left

	local xpText = label(panel, "", 14, MUTED, Enum.Font.Gotham)
	xpText.Position = UDim2.fromOffset(16, 82)
	xpText.Size = UDim2.new(1, -32, 0, 18)
	xpText.TextXAlignment = Enum.TextXAlignment.Left

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.fromOffset(16, 106)
	barBack.Size = UDim2.new(1, -32, 0, 14)
	barBack.BackgroundColor3 = ROW
	barBack.Parent = panel
	corner(barBack, 7)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = GOLD
	barFill.Parent = barBack
	corner(barFill, 7)

	local bonusText = label(panel, "", 14, GREEN)
	bonusText.Position = UDim2.fromOffset(16, 126)
	bonusText.Size = UDim2.new(1, -32, 0, 20)
	bonusText.TextXAlignment = Enum.TextXAlignment.Left

	local rewardsTitle = label(panel, "Level rewards", 16, Color3.new(1, 1, 1))
	rewardsTitle.Position = UDim2.fromOffset(16, 154)
	rewardsTitle.Size = UDim2.new(1, -32, 0, 22)
	rewardsTitle.TextXAlignment = Enum.TextXAlignment.Left

	local list = Instance.new("Frame")
	list.Position = UDim2.fromOffset(16, 180)
	list.Size = UDim2.new(1, -32, 0, ROWS * 34)
	list.BackgroundTransparency = 1
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows = {}
	for i = 1, ROWS do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundColor3 = ROW
		row.LayoutOrder = i
		row.Parent = list
		corner(row, 6)

		local name = label(row, "", 14, Color3.new(1, 1, 1))
		name.Position = UDim2.fromOffset(10, 0)
		name.Size = UDim2.new(0, 70, 1, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left

		local what = label(row, "", 13, GOLD)
		what.Position = UDim2.fromOffset(80, 0)
		what.Size = UDim2.new(1, -170, 1, 0)
		what.TextXAlignment = Enum.TextXAlignment.Left

		local status = label(row, "", 13, MUTED)
		status.AnchorPoint = Vector2.new(1, 0)
		status.Position = UDim2.new(1, -10, 0, 0)
		status.Size = UDim2.fromOffset(80, 30)
		status.TextXAlignment = Enum.TextXAlignment.Right

		rows[i] = { Frame = row, Name = name, What = what, Status = status }
	end

	local claimButton = Instance.new("TextButton")
	claimButton.AnchorPoint = Vector2.new(0.5, 1)
	claimButton.Position = UDim2.new(0.5, 0, 1, -44)
	claimButton.Size = UDim2.new(1, -32, 0, 40)
	claimButton.BackgroundColor3 = GREY
	claimButton.Text = "No rewards to claim"
	claimButton.Font = Enum.Font.GothamBold
	claimButton.TextSize = 15
	claimButton.TextColor3 = Color3.new(1, 1, 1)
	claimButton.Parent = panel
	corner(claimButton, 8)

	local parts = {}
	for _, kind in Levels.XPOrder do
		table.insert(parts, `{kind} +{Levels.XP[kind]}`)
	end
	local footer = label(panel, "XP: " .. table.concat(parts, "  |  "), 12, MUTED, Enum.Font.Gotham)
	footer.AnchorPoint = Vector2.new(0.5, 1)
	footer.Position = UDim2.new(0.5, 0, 1, -14)
	footer.Size = UDim2.new(1, -32, 0, 20)

	-- Level-up banner ----------------------------------------------------------
	local popup = Instance.new("Frame")
	popup.Name = "LevelUpBanner"
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.fromScale(0.5, 0.3)
	popup.Size = UDim2.fromOffset(340, 90)
	popup.BackgroundColor3 = PANEL
	popup.Visible = false
	popup.ZIndex = 5
	popup.Parent = gui
	corner(popup, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = popup
	local popupScale = Instance.new("UIScale")
	popupScale.Parent = popup

	local popupTitle = label(popup, "LEVEL UP!", 26, GOLD)
	popupTitle.Position = UDim2.fromOffset(10, 8)
	popupTitle.Size = UDim2.new(1, -20, 0, 36)
	popupTitle.ZIndex = 6

	local popupSub = label(popup, "", 14, Color3.new(1, 1, 1), Enum.Font.Gotham)
	popupSub.Position = UDim2.fromOffset(10, 46)
	popupSub.Size = UDim2.new(1, -20, 0, 36)
	popupSub.TextWrapped = true
	popupSub.ZIndex = 6

	-- Refresh --------------------------------------------------------------
	local function state()
		local lv = Levels.Clamp(player:GetAttribute("PlayerLevel"))
		local xp = math.max(0, tonumber(player:GetAttribute("PlayerXP")) or 0)
		local claimed = math.clamp(math.floor(tonumber(player:GetAttribute("PlayerClaimed")) or 1), 1, lv)
		return lv, xp, claimed
	end

	local function refresh()
		local lv, xp, claimed = state()
		local need = Levels.XpFor(lv)
		local frac = if need > 0 then math.clamp(xp / need, 0, 1) else 1

		chipLevel.Text = `Lv {lv}`
		chipFill.Size = UDim2.fromScale(frac, 1)
		dot.Visible = lv > claimed

		levelBig.Text = if lv >= Levels.MaxLevel then `Level {lv} (MAX)` else `Level {lv}`
		xpText.Text = if need > 0 then `XP {math.floor(xp)} / {need}` else "Max level reached!"
		barFill.Size = UDim2.fromScale(frac, 1)
		bonusText.Text = string.format("Coin bonus from levels: +%.1f%%", Levels.CoinBonus(lv) * 100)

		local pendingCoins, pendingGems = 0, 0
		for level = claimed + 1, lv do
			local reward = Levels.Reward(level)
			pendingCoins += reward.Coins
			pendingGems += reward.Gems
		end

		for i, row in rows do
			local level = claimed + i
			row.Frame.Visible = level <= Levels.MaxLevel
			if level <= Levels.MaxLevel then
				row.Name.Text = `Level {level}`
				row.What.Text = rewardText(level)
				if level <= lv then
					row.Status.Text = "Ready!"
					row.Status.TextColor3 = GREEN
				else
					row.Status.Text = "Locked"
					row.Status.TextColor3 = MUTED
				end
			end
		end
		rewardsTitle.Text = if claimed >= Levels.MaxLevel then "All level rewards claimed!" else "Level rewards"

		if lv > claimed then
			local text = `Claim {lv - claimed} reward(s): +{pendingCoins} coins`
			if pendingGems > 0 then
				text ..= ` +{pendingGems} gems`
			end
			claimButton.Text = text
			claimButton.BackgroundColor3 = GREEN
		else
			claimButton.Text = "No rewards to claim"
			claimButton.BackgroundColor3 = GREY
		end
	end

	local token = 0
	local function showLevelUp(level: number, gained: number)
		popupTitle.Text = if gained > 1 then `LEVEL UP x{gained}!  Level {level}` else `LEVEL UP!  Level {level}`
		popupSub.Text = string.format("Coin bonus is now +%.1f%%. Open the Lv chip to claim your reward.", Levels.CoinBonus(level) * 100)
		token += 1
		local mine = token
		popup.Visible = true
		popupScale.Scale = 0.6
		TweenService:Create(popupScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(3.5, function()
			if token == mine then
				popup.Visible = false
			end
		end)
	end

	chipButton.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
	end)
	close.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
	claimButton.MouseButton1Click:Connect(function()
		local lv, _, claimed = state()
		if lv > claimed then
			claimRemote:FireServer()
		end
	end)
	levelUpRemote.OnClientEvent:Connect(function(level, gained)
		showLevelUp(Levels.Clamp(level), math.max(1, tonumber(gained) or 1))
	end)

	for _, name in { "PlayerLevel", "PlayerXP", "PlayerClaimed" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return LevelUI
'@
Write-ProjectFile 'src/client/LevelUI.luau' $f_levelui

Info "Step 3/5: Main.server + Main.client + MenuBar me module jodo"
$o1 = @'
local AnalyticsHooks = require(script.Parent.Services.AnalyticsHooks)
'@
$n1 = @'
local LevelService = require(script.Parent.Services.LevelService)
LevelService.Init(DataService) -- player level + XP (change37); AnalyticsHooks se pehle

local AnalyticsHooks = require(script.Parent.Services.AnalyticsHooks)
'@
Patch-ProjectFile 'src/server/Main.server.luau' @(
    @{ Label = 'LevelService'; Old = $o1; New = $n1; Done = 'LevelService.Init(DataService)' }
)

$o2 = @'
-- Unlocks (change27): sab menu UIs ke BAAD, MenuBar se pehle
'@
$n2 = @'
-- Player Level + XP (change37): MenuBar se pehle (panel "ek waqt me ek panel" rule me aata hai)
local LevelUI = require(script.Parent.LevelUI)
LevelUI.Init()

-- Unlocks (change27): sab menu UIs ke BAAD, MenuBar se pehle
'@
Patch-ProjectFile 'src/client/Main.client.luau' @(
    @{ Label = 'LevelUI'; Old = $o2; New = $n2; Done = 'LevelUI.Init()' }
)

$o2b = @'
{ gui = "HousefullQuests" },
'@
$n2b = @'
{ gui = "HousefullLevel", panel = "LevelPanel" },
	{ gui = "HousefullQuests" },
'@
Patch-ProjectFile 'src/client/MenuBar.luau' @(
    @{ Label = 'level panel'; Old = $o2b; New = $n2b; Done = 'HousefullLevel' }
)

Info "Step 4/5: Config version"
$o3 = @'
Version = "0.36.0"
'@
$n3 = @'
Version = "0.37.0"
'@
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = $o3; New = $n3; Done = 'Version = "0.37.0"' }
)

Info "Step 5/5: docs (roadmap + progression plan)"
$o4 = @'
| 31 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
$n4 = @'
| 31 | change37.ps1 | Player Level + XP, level rewards, +0.5% coin bonus per level (see docs/PROGRESSION_PLAN.md for change38-44) |
| 32 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap'; Old = $o4; New = $n4; Done = '| 31 | change37.ps1 |' }
)
$f_plan = @'
# Housefull - Progression Plan (change37 se aage)

Ye plan "Complete Gameplay Progression, Rewards, Equipment, Upgrades" wali design brief ko Housefull ke maujooda code (v0.36.0) par laga kar banaya gaya hai.
Har module ek `changeN.ps1` hai: do baar chalane par kuch nahi badalta, aur server har inaam / kharch check karta hai.

## Pehle ek sachchai
Housefull "level-based" game nahi hai (koi stage nahi jise complete karte hain). Brief ka "level completion" yahan teen cheezon se banta hai:
1. **Player Level** (XP se) - har level-up par inaam + permanent coin bonus. (change37)
2. **Milestones** - job levels, house levels, rebirth, achievements. (change41 me inhe "Milestone Reveal" screen milegi)
3. **Area progression** - naye zones level se khulte hain. (change43)

## Connected loop (isi par sab bana hai)
Kaam karo (job / coin / kharid / place) -> XP -> Player Level -> inaam (coins, gems, materials) -> Equipment -> Enhancement / Evolution
-> zyada kamai + naye skills -> naye areas -> mushkil quests -> Prestige -> dobara naya goal.

## Roadmap

| Module | Script | Kya aata hai | Brief ka hissa |
| --- | --- | --- | --- |
| 37 | change37.ps1 | **Player Level + XP**, level inaam (coins, gems), har level par +0.5% coin bonus, Lv chip + panel + level-up banner | 1, 2, 6 (Player Level), 14 |
| 38 | change38.ps1 | **Inventory + Equipment**: slots (Tool, Accessory, Charm), rarity, equip/unequip, lock, compare. Equipment asli kamai par asar daalta hai (collect, jar, coins). Materials (Enhancement Stone) shuru | 3, 6 (Equipment) |
| 39 | change39.ps1 | **Enhancement + Rarity + Evolution**: item level upgrade (coins + stones), 7 rarity tiers, evolve (level + material + challenge) | 4 |
| 40 | change40.ps1 | **Skill tree**: har level par skill point, 3 branches (Collector, Builder, Trader), passive bonuses, ek respec | 5 |
| 41 | change41.ps1 | **Quests v2**: weekly, story missions, exploration, equipment missions; milestone reveal screen | 8, 2, 14 |
| 42 | change42.ps1 | **Collection Book** + Pet leveling / evolution, set bonuses | 9, 6 (Collection) |
| 43 | change43.ps1 | **Naye areas** (level se khulte hain, naye resources / NPC / quests), building level, production stages | 7, 10, 12 |
| 44 | change44.ps1 | **Prestige / endgame**, co-op events, secure trading review, sounds aur polish | 13, 16, 14 |

Bank, Facilities, Upgrades, Pets, Social, Leaderboards pehle se maujood hain; naye modules unhe jorte hain (naya system alag nahi banate).

## Rules jo har module follow karta hai
- Server hi XP, inaam, upgrade aur equip decide karta hai; client sirf dikhata hai.
- Purane saves chalte rahein (har naya data field default ke saath reconcile hota hai).
- Koi dummy button nahi: jo UI aaye wo kaam kare.
- Maali jhatka narm: coins khatam hon to equipment, level, buildings, trophies kabhi nahi jate.
- Grinding kam: har upgrade ka cost aur level ka XP `shared/*.luau` me tune hota hai.

## change37 ke numbers (tune karne ke liye `src/shared/Levels.luau`)
- Max level 50. Level 1 se 2 ke liye 50 XP, level 10 par 120, level 25 par 490, level 49 par 4850. Kul ~52,800 XP.
- XP: Job 20, Buy 6, Place 4, Coin 1.
- Inaam: level L par `100 x L` coins (raw, multiplier nahi). Har 5wen level par gems (5 se 30). Kul 127,400 coins aur 175 gems.
- Level ka faida: har level par +0.5% coin multiplier (level 50 par +24.5%), baqi multipliers me ADD hota hai.
- Level rebirth par reset nahi hota. Purane players ko shuruati level (house level + rebirth se) milta hai, backpay nahi.
'@
Write-ProjectFile 'docs/PROGRESSION_PLAN.md' $f_plan


Write-Host ""
Ok "change37 complete. Game me ek job karo: +20 XP, level 2 par Lv chip par laal dot aayega. Chip dabao, Claim dabao."
Write-Host "Agla: change38 = Inventory + Equipment (plan: docs/PROGRESSION_PLAN.md)" -ForegroundColor DarkGray