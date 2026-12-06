<#
 change11.ps1 - Housefull : MODULE 3 - House upgrades + Rebirth ("move to a new neighborhood")
 Run from your project folder (after change10.ps1):
   .\change11.ps1            apply the change
   .\change11.ps1 -DryRun    only check and print what would happen

 No backup folder is created. Safety instead:
   - checks the project, that change9 and change10 are installed, and that every edit anchor exists
   - nothing is written if any check fails
   - if a write fails halfway, the original contents (kept in memory) are restored

 What it adds:
   * 5 house levels (Starter Cottage ... Mansion). Each level raises the furniture limit,
     the Income Jar size and the furniture income. The roof color and the sign change with the level.
   * Rebirth: at max level, pay a coin cost to "move to a new neighborhood".
     Resets coins, furniture and house level. Keeps gems, passes, boosts.
     Gives a permanent +25% coin bonus per rebirth and +25 gems.
   * "House" window (press H) to upgrade and rebirth (rebirth needs a second click to confirm).
#>
param([switch]$DryRun)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }
function Bad($m)  { Write-Host "[FAIL] $m" -ForegroundColor Red }

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Full([string]$rel) { return (Join-Path $Root $rel) }
function Save-Text([string]$rel, [string]$text) {
    $full = Full $rel
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $clean = $text.TrimStart("`r", "`n").Replace("`r`n", "`n")
    if (-not $clean.EndsWith("`n")) { $clean += "`n" }
    [System.IO.File]::WriteAllText($full, $clean, $Utf8NoBom)
}

# ---------------------------------------------------------------
# Step 1: safety checks
# ---------------------------------------------------------------
Info "Step 1/5: safety checks in $Root"

$required = @(
    'default.project.json',
    'src\server\Main.server.luau',
    'src\client\Main.client.luau',
    'src\shared\Config.luau',
    'src\shared\Income.luau',
    'src\server\Services\DataService.luau',
    'src\server\Services\FurnitureService.luau',
    'src\server\Services\MonetizationService.luau',
    'src\server\Services\IncomeService.luau',
    'src\client\StoreUI.luau'
)
$missing = @($required | Where-Object { -not (Test-Path (Full $_)) })
if ($missing.Count -gt 0) {
    Bad "Missing files (is this the Housefull folder, and did you run change9 and change10 first?):"
    $missing | ForEach-Object { Write-Host "       $_" -ForegroundColor Red }
    exit 1
}
Ok "Project folder looks right, change9 and change10 are installed"

# originals (raw, for rollback) and working copies (normalized to LF)
$orig = @{}
$mem = @{}
function Get-Mem([string]$rel) {
    if (-not $mem.ContainsKey($rel)) {
        $raw = [System.IO.File]::ReadAllText((Full $rel))
        $orig[$rel] = $raw
        $mem[$rel] = $raw.Replace("`r`n", "`n")
    }
    return $mem[$rel]
}
$changed = New-Object System.Collections.Generic.HashSet[string]

$Patches = @(
    @{ File = 'src\shared\Config.luau'; Optional = $true
       Old = 'Version = "0.9.0",'
       New = 'Version = "0.10.0",' },
    @{ File = 'src\server\Services\DataService.luau'
       Old = 'JarCoins = 0, -- passive income waiting in the Income Jar'
       New = ("HouseLevel = 1, -- house upgrade tier (see Progression.luau)`n`t`tRebirths = 0, -- times moved to a new neighborhood (permanent coin bonus)`n`t`tJarCoins = 0, -- passive income waiting in the Income Jar") },
    @{ File = 'src\server\Services\FurnitureService.luau'
       Old = 'local FurnitureBuilder = require(ReplicatedStorage.Shared.FurnitureBuilder)'
       New = ('local FurnitureBuilder = require(ReplicatedStorage.Shared.FurnitureBuilder)' + "`n" + 'local Progression = require(ReplicatedStorage.Shared.Progression)') },
    @{ File = 'src\server\Services\FurnitureService.luau'
       Old = 'if #data.Placed >= Config.MaxPlacedFurniture then'
       New = 'if #data.Placed >= Progression.MaxFurniture(data.HouseLevel) then' },
    @{ File = 'src\server\Services\FurnitureService.luau'
       Old = 'notify(player, "Your plot is full of furniture!")'
       New = 'notify(player, `Your house is full ({Progression.MaxFurniture(data.HouseLevel)} items). Upgrade it for more space!`)' },
    @{ File = 'src\server\Services\MonetizationService.luau'
       Old = 'local Monetization = require(ReplicatedStorage.Shared.Monetization)'
       New = ('local Monetization = require(ReplicatedStorage.Shared.Monetization)' + "`n" + 'local Progression = require(ReplicatedStorage.Shared.Progression)') },
    @{ File = 'src\server\Services\MonetizationService.luau'
       Old = 'if player.MembershipType == Enum.MembershipType.Premium then'
       New = ("if data then`n`t`ttotal += Progression.RebirthBonus(data.Rebirths)`n`tend`n`tif player.MembershipType == Enum.MembershipType.Premium then") },
    @{ File = 'src\server\Main.server.luau'
       Old = 'local IncomeService = require(script.Parent.Services.IncomeService)'
       New = ('local ProgressionService = require(script.Parent.Services.ProgressionService)' + "`n" + 'local IncomeService = require(script.Parent.Services.IncomeService)') },
    @{ File = 'src\server\Main.server.luau'
       Old = 'IncomeService.Init(DataService, PlotService)'
       New = ('ProgressionService.Init(DataService, PlotService) -- house upgrades + rebirth' + "`n" + 'IncomeService.Init(DataService, PlotService)') },
    @{ File = 'src\client\Main.client.luau'
       Old = 'local StoreUI = require(script.Parent.StoreUI)'
       New = ('local StoreUI = require(script.Parent.StoreUI)' + "`n" + 'local ProgressUI = require(script.Parent.ProgressUI)') },
    @{ File = 'src\client\Main.client.luau'
       Old = 'StoreUI.Init()'
       New = ('StoreUI.Init()' + "`n" + 'ProgressUI.Init()') },
    @{ File = 'src\client\StoreUI.luau'
       Old = 'panel.Visible = open'
       New = ("panel.Visible = open`n`t`tif open then`n`t`t`tlocal progressGui = player.PlayerGui:FindFirstChild(`"HousefullProgress`")`n`t`t`tlocal progressPanel = progressGui and progressGui:FindFirstChild(`"ProgressPanel`")`n`t`t`tif progressPanel then`n`t`t`t`tprogressPanel.Visible = false`n`t`t`tend`n`t`tend") }
)

$problems = @()
foreach ($p in $Patches) {
    $c = Get-Mem $p.File
    if ($c.Contains($p.New)) {
        Info ("Already applied: " + $p.File)
        continue
    }
    $i = $c.IndexOf($p.Old, [System.StringComparison]::Ordinal)
    if ($i -lt 0) {
        if ($p.Optional) { Warn "Optional anchor not found in $($p.File): $($p.Old)"; continue }
        $problems += "$($p.File): anchor not found -> $($p.Old)"
        continue
    }
    $mem[$p.File] = $c.Substring(0, $i) + $p.New + $c.Substring($i + $p.Old.Length)
    [void]$changed.Add($p.File)
}

# IncomeService is rewritten completely so it uses house levels (it is the file from change10)
$isRel = 'src\server\Services\IncomeService.luau'
$isOld = Get-Mem $isRel
$rewriteIncome = $true
if ($isOld.Contains('Progression')) {
    Info "IncomeService already uses house levels - not rewriting"
    $rewriteIncome = $false
} elseif (-not $isOld.Contains('function IncomeService.Init') -or -not $isOld.Contains('local function collect')) {
    $problems += "$isRel does not look like the expected IncomeService from change10"
}

if ($problems.Count -gt 0) {
    Bad "Safety check failed. NOTHING was changed."
    $problems | ForEach-Object { Write-Host "       $_" -ForegroundColor Red }
    Bad "Your local files differ from what this script expects. Send me those files and I will adjust."
    exit 1
}
Ok "All anchors found"

$newFiles = @(
    'src\shared\Progression.luau',
    'src\server\Services\ProgressionService.luau',
    'src\client\ProgressUI.luau'
)

if ($DryRun) {
    foreach ($nf in $newFiles) { Info "DryRun: would create $nf" }
    if ($rewriteIncome) { Info "DryRun: would rewrite $isRel" }
    foreach ($f in $changed) { Info "DryRun: would patch $f" }
    Ok "DryRun finished, nothing written"
    exit 0
}

$createdNew = New-Object System.Collections.Generic.List[string]
foreach ($nf in $newFiles) { if (-not (Test-Path (Full $nf))) { $createdNew.Add($nf) } }

try {

# ---------------------------------------------------------------
# Step 2: shared progression table
# ---------------------------------------------------------------
Info "Step 2/5: Progression.luau (levels and rebirth numbers you can tune)"

Save-Text 'src\shared\Progression.luau' @'
--!nonstrict
-- House levels and Rebirth rules. Shared so the UI can show them; the SERVER enforces everything.
-- Tune the numbers here. Level 1 is free, every next level costs more and pays more.

local Progression = {}

Progression.Levels = {
	{ Name = "Starter Cottage", Cost = 0, MaxFurniture = 20, JarHours = 1, IncomeMult = 1.0, RoofColor = Color3.fromRGB(150, 60, 50), RoofMaterial = Enum.Material.Slate },
	{ Name = "Cozy Home", Cost = 500, MaxFurniture = 30, JarHours = 2, IncomeMult = 1.2, RoofColor = Color3.fromRGB(70, 100, 150), RoofMaterial = Enum.Material.Slate },
	{ Name = "Family House", Cost = 2000, MaxFurniture = 40, JarHours = 3, IncomeMult = 1.5, RoofColor = Color3.fromRGB(60, 130, 80), RoofMaterial = Enum.Material.Slate },
	{ Name = "Big House", Cost = 8000, MaxFurniture = 50, JarHours = 4, IncomeMult = 1.9, RoofColor = Color3.fromRGB(120, 80, 160), RoofMaterial = Enum.Material.Slate },
	{ Name = "Mansion", Cost = 30000, MaxFurniture = 60, JarHours = 6, IncomeMult = 2.5, RoofColor = Color3.fromRGB(220, 175, 60), RoofMaterial = Enum.Material.Metal },
}

Progression.Rebirth = {
	BaseCost = 50000, -- coins for the first rebirth
	CostGrowth = 1.5, -- every rebirth costs this much more than the last
	BonusPerRebirth = 0.25, -- permanent coin bonus added to the multiplier
	GemsPerRebirth = 25, -- free gems as a reward
}

Progression.Neighborhoods = { "Sunny Street", "Maple Heights", "Lakeview", "Hilltop", "Golden Bay", "Skyline" }

function Progression.ClampLevel(level: number?): number
	return math.clamp(level or 1, 1, #Progression.Levels)
end

function Progression.LevelDef(level: number?)
	return Progression.Levels[Progression.ClampLevel(level)]
end

function Progression.MaxFurniture(level: number?): number
	return Progression.LevelDef(level).MaxFurniture
end

function Progression.RebirthBonus(rebirths: number?): number
	return (rebirths or 0) * Progression.Rebirth.BonusPerRebirth
end

function Progression.RebirthCost(rebirths: number?): number
	return math.floor(Progression.Rebirth.BaseCost * Progression.Rebirth.CostGrowth ^ (rebirths or 0))
end

function Progression.NeighborhoodName(rebirths: number?): string
	return Progression.Neighborhoods[((rebirths or 0) % #Progression.Neighborhoods) + 1]
end

return Progression
'@
Ok "Wrote: src\shared\Progression.luau"

# ---------------------------------------------------------------
# Step 3: ProgressionService
# ---------------------------------------------------------------
Info "Step 3/5: ProgressionService.luau (upgrade + rebirth, server-authoritative)"

Save-Text 'src\server\Services\ProgressionService.luau' @'
--!nonstrict
-- ProgressionService: house upgrades and Rebirth. The client only asks; the server checks and applies.
-- Remote: ReplicatedStorage.Remotes.ProgressAction ("Upgrade" | "Rebirth").
-- Replicates HouseLevel and Rebirths to the client through player attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)

local ProgressionService = {}

local DataService
local PlotService
local remotes = {}
local lastAction = {} -- [Player] = os.clock()
local plotOf = {} -- [Player] = plot Model (remembered so we can reset it when the player leaves)

local ACTION_COOLDOWN = 0.5
local DEFAULT_ROOF_COLOR = Color3.fromRGB(150, 60, 50)

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

local function refreshAttributes(player: Player, data)
	player:SetAttribute("HouseLevel", Progression.ClampLevel(data.HouseLevel))
	player:SetAttribute("Rebirths", data.Rebirths or 0)
end

local function signLabel(plot: Model)
	local sign = plot:FindFirstChild("Sign")
	local gui = sign and sign:FindFirstChild("SurfaceGui")
	return gui and gui:FindFirstChild("Label")
end

-- Roof color / material and the sign text follow the house level.
local function applyVisuals(player: Player, data)
	local plot = plotOf[player]
	if not plot then
		return
	end
	local level = Progression.ClampLevel(data.HouseLevel)
	local def = Progression.LevelDef(level)
	local house = plot:FindFirstChild("House")
	local roof = house and house:FindFirstChild("Roof")
	if roof then
		roof.Color = def.RoofColor
		roof.Material = def.RoofMaterial
	end
	local label = signLabel(plot)
	if label then
		label.Text = `{player.DisplayName}'s House - Lv {level}`
	end
end

local function upgradeHouse(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local level = Progression.ClampLevel(data.HouseLevel)
	local nextDef = Progression.Levels[level + 1]
	if not nextDef then
		notify(player, "Your house is already fully upgraded!")
		return
	end
	if not DataService.TrySpend(player, nextDef.Cost) then
		notify(player, `You need {nextDef.Cost} coins for the {nextDef.Name}.`)
		return
	end
	data.HouseLevel = level + 1
	refreshAttributes(player, data)
	applyVisuals(player, data)
	notify(player, `House upgraded: {nextDef.Name}!`)
end

local function rebirth(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local level = Progression.ClampLevel(data.HouseLevel)
	if level < #Progression.Levels then
		notify(player, `Upgrade your house to the {Progression.Levels[#Progression.Levels].Name} first.`)
		return
	end
	local rebirths = data.Rebirths or 0
	local cost = Progression.RebirthCost(rebirths)
	if DataService.GetCoins(player) < cost then
		notify(player, `You need {cost} coins to move to a new neighborhood.`)
		return
	end

	-- Reset progress, keep gems, passes, boosts and receipts
	DataService.TrySpend(player, DataService.GetCoins(player))
	if Config.StartingCoins > 0 then
		DataService.AddCoins(player, Config.StartingCoins, true)
	end
	data.Inventory = {}
	data.Placed = {}
	data.JarCoins = 0
	data.HouseLevel = 1
	data.Rebirths = rebirths + 1

	local plot = plotOf[player]
	local furniture = plot and plot:FindFirstChild("Furniture")
	if furniture then
		furniture:ClearAllChildren()
	end

	DataService.AddGems(player, Progression.Rebirth.GemsPerRebirth)
	refreshAttributes(player, data)
	applyVisuals(player, data)
	remotes.StateUpdate:FireClient(player, { Inventory = data.Inventory })

	local bonusPercent = math.floor(Progression.RebirthBonus(data.Rebirths) * 100)
	notify(player, `Welcome to {Progression.NeighborhoodName(data.Rebirths)}! Permanent coin bonus: +{bonusPercent}%`)
	task.spawn(DataService.Save, player)
end

local function onAction(player: Player, action)
	if typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < ACTION_COOLDOWN then
		return
	end
	lastAction[player] = now

	if action == "Upgrade" then
		upgradeHouse(player)
	elseif action == "Rebirth" then
		rebirth(player)
	end
end

local function setupPlayer(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	refreshAttributes(player, data)

	local plot
	for _ = 1, 50 do
		plot = PlotService.GetPlot(player)
		if plot or not player.Parent then
			break
		end
		task.wait(0.1)
	end
	if not plot or not player.Parent then
		return
	end
	plotOf[player] = plot
	applyVisuals(player, data)
end

function ProgressionService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService

	local folder = ReplicatedStorage:WaitForChild("Remotes")
	remotes.Notify = folder:WaitForChild("Notify")
	remotes.StateUpdate = folder:WaitForChild("StateUpdate")
	local action = Instance.new("RemoteEvent")
	action.Name = "ProgressAction"
	action.Parent = folder
	action.OnServerEvent:Connect(onAction)

	DataService.OnLoaded(setupPlayer)

	Players.PlayerRemoving:Connect(function(player)
		local plot = plotOf[player]
		if plot then
			local house = plot:FindFirstChild("House")
			local roof = house and house:FindFirstChild("Roof")
			if roof then
				roof.Color = DEFAULT_ROOF_COLOR
				roof.Material = Enum.Material.Slate
			end
		end
		plotOf[player] = nil
		lastAction[player] = nil
	end)
end

return ProgressionService
'@
Ok "Wrote: src\server\Services\ProgressionService.luau"

# ---------------------------------------------------------------
# Step 4: ProgressUI
# ---------------------------------------------------------------
Info "Step 4/5: ProgressUI.luau (House window, press H)"

Save-Text 'src\client\ProgressUI.luau' @'
--!nonstrict
-- ProgressUI: "House" window (press H) to upgrade the house and to Rebirth.
-- The client only displays and asks; the server checks everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Progression = require(ReplicatedStorage.Shared.Progression)

local ProgressUI = {}

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 210, 80)
local GREY = Color3.fromRGB(170, 175, 190)
local BTN_READY = Color3.fromRGB(110, 210, 120)
local BTN_LOCKED = Color3.fromRGB(110, 115, 125)
local BTN_REBIRTH = Color3.fromRGB(255, 160, 120)

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function makeLabel(parent: Instance, text: string, size: number, color: Color3, bold: boolean?)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local function makeButton(parent: Instance, text: string, color: Color3)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.TextColor3 = Color3.fromRGB(20, 20, 20)
	button.BackgroundColor3 = color
	button.AutoButtonColor = true
	button.Parent = parent
	corner(button, 8)
	return button
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local withCommas = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (withCommas:gsub("^,", ""))
end

local function statsText(def): string
	return `Furniture limit: {def.MaxFurniture}\nIncome Jar holds: {def.JarHours}h of income\nFurniture income: x{def.IncomeMult}`
end

function ProgressUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local progressAction = remotes:WaitForChild("ProgressAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullProgress"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Button next to Shop and Store
	local toggle = makeButton(gui, "House (H)", Color3.fromRGB(255, 190, 130))
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 292, 1, -16)
	toggle.Size = UDim2.fromOffset(130, 44)
	toggle.TextSize = 18

	-- Panel (centered)
	local panel = Instance.new("Frame")
	panel.Name = "ProgressPanel"
	panel.Visible = false
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(460, 540)
	panel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	panel.Parent = gui
	corner(panel, 12)

	local title = makeLabel(panel, "My House", 22, WHITE, true)
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(0.5, 0, 0, 32)

	local close = makeButton(panel, "X", Color3.fromRGB(230, 90, 90))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(34, 30)

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromOffset(14, 50)
	content.Size = UDim2.new(1, -28, 1, -62)
	content.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = content

	local order = 0
	local function add(inst: GuiObject, height: number)
		order += 1
		inst.LayoutOrder = order
		inst.Size = UDim2.new(1, 0, 0, height)
		return inst
	end

	local currentTitle = add(makeLabel(content, "", 19, GOLD, true), 26)
	local currentStats = add(makeLabel(content, "", 14, WHITE), 54)
	local nextTitle = add(makeLabel(content, "", 16, WHITE, true), 24)
	local nextStats = add(makeLabel(content, "", 14, GREY), 54)
	local upgradeButton = add(makeButton(content, "", BTN_READY), 42)
	local rebirthHeader = add(makeLabel(content, "Move to a new neighborhood", 19, GOLD, true), 30)
	local rebirthInfo = add(makeLabel(content, "", 14, WHITE), 110)
	local rebirthButton = add(makeButton(content, "", BTN_REBIRTH), 42)

	local confirmUntil = 0

	local function coins(): number
		local stats = player:FindFirstChild("leaderstats")
		local value = stats and stats:FindFirstChild("Coins")
		return value and value.Value or 0
	end

	local function refresh()
		local level = Progression.ClampLevel(player:GetAttribute("HouseLevel") or 1)
		local rebirths = player:GetAttribute("Rebirths") or 0
		local balance = coins()
		local def = Progression.Levels[level]

		currentTitle.Text = `Lv {level} - {def.Name}`
		currentStats.Text = statsText(def)

		local nextDef = Progression.Levels[level + 1]
		if nextDef then
			nextTitle.Text = `Next: Lv {level + 1} - {nextDef.Name}`
			nextStats.Text = statsText(nextDef)
			upgradeButton.Text = `Upgrade  -  {formatNumber(nextDef.Cost)} coins`
			upgradeButton.BackgroundColor3 = if balance >= nextDef.Cost then BTN_READY else BTN_LOCKED
			upgradeButton.Visible = true
		else
			nextTitle.Text = "Your house is fully upgraded!"
			nextStats.Text = "You can move to a bigger neighborhood below."
			upgradeButton.Visible = false
		end

		local cost = Progression.RebirthCost(rebirths)
		local bonusNow = math.floor(Progression.RebirthBonus(rebirths) * 100)
		local bonusGain = math.floor(Progression.Rebirth.BonusPerRebirth * 100)
		rebirthInfo.Text = `Neighborhood: {Progression.NeighborhoodName(rebirths)}\nMoves so far: {rebirths}   Permanent coin bonus: +{bonusNow}%\nNeeds: Lv {#Progression.Levels} house and {formatNumber(cost)} coins\nReward: +{bonusGain}% permanent coin bonus and +{Progression.Rebirth.GemsPerRebirth} gems.\nResets your coins, furniture and house level.`

		local canRebirth = level >= #Progression.Levels and balance >= cost
		if os.clock() < confirmUntil then
			rebirthButton.Text = "Click again to confirm!"
		else
			rebirthButton.Text = `Move to {Progression.NeighborhoodName(rebirths + 1)}`
		end
		rebirthButton.BackgroundColor3 = if canRebirth then BTN_REBIRTH else BTN_LOCKED
	end

	upgradeButton.Activated:Connect(function()
		progressAction:FireServer("Upgrade")
	end)

	rebirthButton.Activated:Connect(function()
		local level = Progression.ClampLevel(player:GetAttribute("HouseLevel") or 1)
		local cost = Progression.RebirthCost(player:GetAttribute("Rebirths") or 0)
		local eligible = level >= #Progression.Levels and coins() >= cost
		if not eligible then
			progressAction:FireServer("Rebirth") -- the server explains what is missing
			return
		end
		if os.clock() < confirmUntil then
			confirmUntil = 0
			progressAction:FireServer("Rebirth")
		else
			confirmUntil = os.clock() + 4
			task.delay(4.1, refresh)
		end
		refresh()
	end)

	player:GetAttributeChangedSignal("HouseLevel"):Connect(refresh)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local value = stats:WaitForChild("Coins")
		value.Changed:Connect(refresh)
		refresh()
	end)
	refresh()

	-- Open / close (closes the other panels so they never overlap)
	local function setOpen(open: boolean)
		panel.Visible = open
		if open then
			refresh()
			local shopGui = player.PlayerGui:FindFirstChild("HousefullUI")
			local shopPanel = shopGui and shopGui:FindFirstChild("ShopPanel")
			if shopPanel then
				shopPanel.Visible = false
			end
			local storeGui = player.PlayerGui:FindFirstChild("HousefullStore")
			local storePanel = storeGui and storeGui:FindFirstChild("StorePanel")
			if storePanel then
				storePanel.Visible = false
			end
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.H then
			setOpen(not panel.Visible)
		end
	end)
end

return ProgressUI
'@
Ok "Wrote: src\client\ProgressUI.luau"

# ---------------------------------------------------------------
# Step 5: IncomeService rewrite + patches
# ---------------------------------------------------------------
Info "Step 5/5: IncomeService uses house levels, patching existing files"

if ($rewriteIncome) {
Save-Text $isRel @'
--!nonstrict
-- IncomeService: placed furniture earns coins over time into an Income Jar on your plot.
-- Hold E at the jar to collect. Offline earnings fill the jar while you are away.
-- Collecting goes through DataService.AddCoins, so the coin multiplier (passes, boost, Premium, rebirths) applies.
-- House level (Progression.luau) raises the furniture income and the jar size.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Income = require(ReplicatedStorage.Shared.Income)
local Progression = require(ReplicatedStorage.Shared.Progression)

local IncomeService = {}

local DataService
local PlotService
local remotes = {}
local jars = {} -- [Player] = { Model, Body, Label }
local lastAuto = {} -- [Player] = os.clock()

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

-- Coins per second from all placed furniture, boosted by the house level.
local function computeRate(data): number
	local rate = 0
	for _, entry in data.Placed do
		rate += Income.PerSecond[entry.Id] or 0
	end
	return rate * Progression.LevelDef(data.HouseLevel).IncomeMult
end

-- How many coins the jar can hold.
local function jarCap(data, rate: number): number
	return rate * Progression.LevelDef(data.HouseLevel).JarHours * 3600
end

-- Moves the jar contents into the wallet. Returns coins gained (after the multiplier).
local function collect(player: Player, auto: boolean): number
	local data = DataService.GetData(player)
	if not data then
		return 0
	end
	local amount = math.floor(data.JarCoins)
	if amount < 1 then
		if not auto then
			notify(player, "The jar is empty. Place more furniture to earn more!")
		end
		return 0
	end
	data.JarCoins -= amount
	local gained = DataService.AddCoins(player, amount)
	local jar = jars[player]
	if not auto and jar then
		remotes.CoinCollected:FireClient(player, gained, jar.Body.Position)
	end
	return gained
end

local function buildJar(plot: Model, player: Player)
	local floor = plot:FindFirstChild("Floor")
	if not floor then
		return nil
	end
	local top = floor.Position.Y + floor.Size.Y / 2
	local center = Vector3.new(floor.Position.X - 19, top, floor.Position.Z + 19)

	local model = Instance.new("Model")
	model.Name = "IncomeJar"

	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Size = Vector3.new(3.4, 0.6, 3.4)
	base.Position = center + Vector3.new(0, 0.3, 0)
	base.Color = Color3.fromRGB(120, 85, 55)
	base.Material = Enum.Material.Wood
	base.Parent = model

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Anchored = true
	body.Size = Vector3.new(4, 4, 4)
	body.Position = center + Vector3.new(0, 2.6, 0)
	body.Color = Color3.fromRGB(255, 200, 40)
	body.Material = Enum.Material.Neon
	body.Parent = model

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 80)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.MaxDistance = 70
	gui.Parent = body

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(255, 215, 80)
	label.TextStrokeTransparency = 0.4
	label.Text = "Income Jar"
	label.Parent = gui

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Collect"
	prompt.ObjectText = "Income Jar"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(who)
		if who ~= player then
			notify(who, "That is not your jar.")
			return
		end
		collect(player, false)
	end)

	model.PrimaryPart = body
	model.Parent = plot
	return { Model = model, Body = body, Label = label }
end

-- Coins the house earned while the player was away go into the jar (never above its capacity).
local function applyOffline(player: Player, data)
	if data.LastSeen <= 0 then
		return
	end
	local rate = computeRate(data)
	if rate <= 0 then
		return
	end
	local elapsed = math.clamp(os.time() - data.LastSeen, 0, Income.OfflineMaxSeconds)
	local cap = jarCap(data, rate)
	local add = math.max(0, math.min(rate * elapsed * Income.OfflineFraction, cap - data.JarCoins))
	data.JarCoins += add
	if add >= 1 then
		task.delay(4, function()
			if player.Parent then
				notify(player, `Welcome back! Your house earned {math.floor(add)} coins while you were away. Collect them at your Income Jar.`)
			end
		end)
	end
end

local function tickPlayer(player: Player, dt: number)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local rate = computeRate(data)
	local cap = jarCap(data, rate)
	if data.JarCoins < cap then
		data.JarCoins = math.min(cap, data.JarCoins + rate * dt)
	end
	data.LastSeen = os.time()
	player:SetAttribute("IncomeRate", rate)

	local jar = jars[player]
	if jar then
		jar.Label.Text = string.format("Income Jar\n%d / %d\n+%.2f coins/s", math.floor(data.JarCoins), math.floor(cap), rate)
	end

	if player:GetAttribute("Owns_AutoCollect") then
		local now = os.clock()
		if now - (lastAuto[player] or 0) >= Income.AutoCollectEvery then
			lastAuto[player] = now
			collect(player, true)
		end
	end
end

local function setupPlayer(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	applyOffline(player, data)
	data.LastSeen = os.time()

	local plot
	for _ = 1, 50 do
		plot = PlotService.GetPlot(player)
		if plot or not player.Parent then
			break
		end
		task.wait(0.1)
	end
	if not plot or not player.Parent then
		return
	end
	if jars[player] then
		jars[player].Model:Destroy()
	end
	jars[player] = buildJar(plot, player)
end

function IncomeService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService

	local folder = ReplicatedStorage:WaitForChild("Remotes")
	remotes.Notify = folder:WaitForChild("Notify")
	remotes.CoinCollected = folder:WaitForChild("CoinCollected")

	DataService.OnLoaded(setupPlayer)

	Players.PlayerRemoving:Connect(function(player)
		local jar = jars[player]
		if jar then
			jar.Model:Destroy()
		end
		jars[player] = nil
		lastAuto[player] = nil
	end)

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			local dt = math.min(now - last, 5)
			last = now
			for _, player in Players:GetPlayers() do
				tickPlayer(player, dt)
			end
		end
	end)
end

return IncomeService
'@
Ok "Rewrote: $isRel"
}

foreach ($rel in $changed) {
    Save-Text $rel $mem[$rel]
    Ok "Patched: $rel"
}

} catch {
    Bad "Something failed: $($_.Exception.Message)"
    Warn "Restoring original files..."
    foreach ($rel in $orig.Keys) {
        [System.IO.File]::WriteAllText((Full $rel), $orig[$rel], $Utf8NoBom)
    }
    foreach ($nf in $createdNew) {
        $f = Full $nf
        if (Test-Path $f) { Remove-Item $f -Force }
    }
    Bad "Rolled back. Nothing is changed. Error above."
    exit 1
}

Write-Host ""
Ok "change11.ps1 done - Module 3 (house upgrades + rebirth) applied"
Write-Host ""
Write-Host "NEXT STEPS" -ForegroundColor White
Write-Host "  1. Studio (rojo serve + Connect) then Play"
Write-Host "  2. Press H (or the House button): upgrade the house, watch the roof and sign change"
Write-Host "  3. Existing players keep their furniture; new placements follow the level limit (Lv 1 = 20 items)"
Write-Host "  4. At Lv 5 with enough coins, Rebirth gives a permanent coin bonus and gems"
Write-Host "  5. Quick test tip: lower BaseCost / level costs in src\shared\Progression.luau"
Write-Host "  Next module: change12.ps1 = daily rewards, quests, achievements"
Write-Host ""