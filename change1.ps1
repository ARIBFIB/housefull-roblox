<#
 change10.ps1 - Housefull : Missions + Facilities screens on UIKit (Module 48)
 Project folder se run karo (change9 = Shop + Skills ke baad):
   .\change10.ps1            (dobara chalane par kuch nahi badalta)
   .\change10.ps1 -Force     (sirf naye files dobara likhne ke liye)

 Module-wise kya aata hai:
   1. Missions (MissionUI.luau)    UIKit Panel + Card. Ab 2 Tabs: Story / Weekly. Jis tab me claim karne layak mission ho uspar laal nuqta.
                                   Claim = Success button; adhura mission "2/5" disabled + wajah ("Not finished yet (2/5)"); khatam "Done".
                                   Progress bar UIKit se (poora hone par hari). Weekly bonus ka "1/3" count. Milestone banner design tokens aur
                                   Unlock sound ke saath.
   2. Facilities (FacilityUI.luau) UIKit Panel + Card, lambi list scroll hoti hai (phone par UIScale). Collect All = Success (kuch na ho to disabled
                                   + wajah). Har facility: stored bar (bhar jaye to hari), Build / Upgrade, "Need X more coins (you have Y)",
                                   Locked ("Needs a ... first"), MAX. Button sirf halat badalne par update hota hai (har second flicker nahi).
   3. Version / docs               Config 0.46.0, docs/UI_DESIGN_SYSTEM.md, GAME_DESIGN roadmap.

 Zaroori: gui / panel ke naam waise hi (HousefullMissions / MissionPanel, HousefullFacilities / FacilityPanel): MenuBar, WorldUI, UnlockUI
 inhe naam se dhoondte hain.
 Overwrite hone wali files: MissionUI.luau, FacilityUI.luau (sirf agar purani wali hon; aap ne badli hui hon to chhodi jati hain), Config.luau, docs.
 Koi _backup folder nahi banta.

 Testing: Missions kholo: Story / Weekly tab, adhure mission par disabled button dabao (toast), poora ho to Claim. Facilities kholo: Build / Need
 button, Collect All, aur jo facility lock hai uspar Locked dabao (toast me kaunsa house chahiye).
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

# Maujooda file ko naye content se badalta hai (BINA backup ke), sirf agar purani file me $OldMarker mile
# aur naye content ka $NewMarker abhi na ho. Aap ne file apni marzi se badli ho to chhod deta hai.
function Replace-IfOld([string]$RelPath, [string]$Content, [string]$OldMarker, [string]$NewMarker) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $old = Normalize ([System.IO.File]::ReadAllText($full))
    if ($old.Contains($NewMarker)) { Info "Already up to date: $RelPath"; return }
    if (-not $old.Contains($OldMarker)) { Warn "$RelPath badli hui lagti hai (purana marker nahi mila). Chhoda. Zaroorat ho to -Force ke bina haath se badlo."; return }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Rewrote: $RelPath"
}

# Ek file me kai (old -> new) badlaav. Har badlaav ke liye:
#   - agar Done (nishani) pehle se file me hai -> skip (idempotent)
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

# ---- Pehle check ----
foreach ($need in 'src/shared/Config.luau','src/client/UIKit.luau','src/client/MissionUI.luau','src/client/FacilityUI.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Ye script Housefull project folder se chalao. Ab ruk raha hoon."
        return
    }
}
$kit = [System.IO.File]::ReadAllText((Join-Path $Root 'src/client/UIKit.luau'))
if (-not $kit.Contains('function UIKit.Tabs') -or -not $kit.Contains('function UIKit.SetLocked')) {
    Warn "change8.ps1 (UI Design System v2) abhi tak nahi laga. Pehle change8.ps1 aur change9.ps1 chalao, phir ye script. Ab ruk raha hoon."
    return
}

# =====================================================================
# 1) Missions screen
# =====================================================================
$missionUi = @'
--!nonstrict
-- MissionUI (change10): "Missions" panel (Story + Weekly tabs) aur Milestone Reveal banner, ab UIKit design system se.
-- Sab numbers server (MissionState) se aate hain. Tab par laal nuqta = us tab me claim karne layak mission hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIKit = require(script.Parent.UIKit)
local Sfx = require(script.Parent.Sfx)

local MissionUI = {}

local CARD_HEIGHT = 84
local GAP = Theme.Space.S

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	local days = seconds // 86400
	local hours = (seconds % 86400) // 3600
	local minutes = (seconds % 3600) // 60
	if days > 0 then
		return `{days}d {hours}h`
	end
	return `{hours}h {minutes}m`
end

local function rewardText(coins, gems)
	local text = `Reward: {coins} coins`
	if gems and gems > 0 then
		text ..= ` + {gems} gems`
	end
	return text
end

function MissionUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("MissionState")
	local claimRemote = remotes:WaitForChild("MissionClaim")
	local requestRemote = remotes:WaitForChild("MissionRequest")
	local milestoneRemote = remotes:WaitForChild("MissionMilestone")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullMissions"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "MissionsToggle", Text = "Missions", Variant = "Success" })

	local panel, content = UIKit.Panel(gui, {
		Name = "MissionPanel",
		Title = "Missions",
		Size = UDim2.fromOffset(440, 540),
	})

	local activeTab = "story"
	local rebuild = nil -- neeche banta hai (Tabs ka OnChanged ise bulata hai)
	local state = nil
	local stateTime = 0
	local weeklyHeader = nil

	local tabs = UIKit.Tabs(content, {
		Tabs = {
			{ Id = "story", Text = "Story" },
			{ Id = "weekly", Text = "Weekly" },
		},
		Active = "story",
		OnChanged = function(id)
			activeTab = id
			rebuild()
		end,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(0, Theme.Button.HeightCompact + GAP)
	scroll.Size = UDim2.new(1, 0, 1, -(Theme.Button.HeightCompact + GAP))
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = content

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = scroll

	-- Milestone Reveal banner (panel band ho tab bhi dikhta hai)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.28)
	banner.Size = UDim2.fromOffset(380, 120)
	banner.BackgroundColor3 = Theme.Colors.Surface
	banner.Visible = false
	banner.ZIndex = 20
	banner.Parent = gui
	UIKit.Corner(banner, Theme.Radii.Lg)
	UIKit.Stroke(banner, Theme.Colors.Accent, 3, 0)

	local bannerTitle = UIKit.Text(banner, "MILESTONE!", "Heading", Theme.Colors.Accent)
	bannerTitle.TextXAlignment = Enum.TextXAlignment.Center
	bannerTitle.Position = UDim2.fromOffset(0, 10)
	bannerTitle.Size = UDim2.new(1, 0, 0, 34)
	bannerTitle.ZIndex = 21
	local bannerText = UIKit.Text(banner, "", "Section", Theme.Colors.Text)
	bannerText.TextXAlignment = Enum.TextXAlignment.Center
	bannerText.Position = UDim2.fromOffset(8, 50)
	bannerText.Size = UDim2.new(1, -16, 0, 26)
	bannerText.ZIndex = 21
	local bannerReward = UIKit.Text(banner, "", "Sub", Theme.Colors.Success)
	bannerReward.TextXAlignment = Enum.TextXAlignment.Center
	bannerReward.Position = UDim2.fromOffset(8, 80)
	bannerReward.Size = UDim2.new(1, -16, 0, 24)
	bannerReward.ZIndex = 21

	local bannerToken = 0
	milestoneRemote.OnClientEvent:Connect(function(info)
		if type(info) ~= "table" then
			return
		end
		bannerToken += 1
		local token = bannerToken
		bannerTitle.Text = `MILESTONE {info.Step}/{info.Total}!`
		bannerText.Text = tostring(info.Title or "")
		bannerReward.Text = rewardText(tonumber(info.Coins) or 0, tonumber(info.Gems) or 0)
		banner.Size = UDim2.fromOffset(300, 96)
		banner.Visible = true
		Sfx.Play("Unlock")
		TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 120) }):Play()
		task.delay(3.5, function()
			if bannerToken == token then
				banner.Visible = false
			end
		end)
	end)

	local function addHeader(order, text, color)
		local header = UIKit.Text(scroll, text, "Sub", color)
		header.LayoutOrder = order
		header.Size = UDim2.new(1, -8, 0, 24)
		return header
	end

	local function addNote(order, text, color)
		local note = UIKit.Text(scroll, text, "Desc", color or Theme.Colors.Muted)
		note.LayoutOrder = order
		note.Size = UDim2.new(1, -8, 0, 20)
		return note
	end

	-- Ek mission card. onClaim: Claim dabane par.
	local function addCard(order, name, progress, goal, coins, gems, claimed, onClaim)
		local card = UIKit.Card(scroll, { Name = "Mission", Height = CARD_HEIGHT, LayoutOrder = order })
		card.Size = UDim2.new(1, -8, 0, CARD_HEIGHT)

		local nameLabel = UIKit.Text(card, name, "Item")
		nameLabel.Position = UDim2.fromOffset(12, 6)
		nameLabel.Size = UDim2.new(1, -110, 0, 22)

		local rewardLabel = UIKit.Text(card, rewardText(coins, gems), "Desc", Theme.Colors.Success)
		rewardLabel.Position = UDim2.fromOffset(12, 30)
		rewardLabel.Size = UDim2.new(1, -110, 0, 16)

		local bar = UIKit.ProgressBar(card, { Height = 10 })
		bar.Frame.Position = UDim2.fromOffset(12, 54)
		bar.Frame.Size = UDim2.new(1, -118, 0, 10)
		bar.Set(if claimed then goal else progress, goal, "")

		local progressLabel = UIKit.Text(card, `{math.min(progress, goal)}/{goal}`, "Small", Theme.Colors.Muted)
		progressLabel.Position = UDim2.fromOffset(12, 66)
		progressLabel.Size = UDim2.new(1, -118, 0, 14)

		local button = UIKit.Button(card, {
			Name = "Claim",
			Text = "Claim",
			Variant = "Success",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(86, 54),
			OnClick = onClaim,
		})
		if claimed then
			button.Text = "Done"
			UIKit.SetEnabled(button, false, "Already claimed")
		elseif progress < goal then
			button.Text = `{progress}/{goal}`
			UIKit.SetEnabled(button, false, `Not finished yet ({progress}/{goal})`)
		end
	end

	local function storyClaimable(): boolean
		local story = state and state.Story
		return story ~= nil and not story.Done and story.Progress >= story.Goal
	end

	local function weeklyClaimable(): boolean
		for _, quest in (state and state.Weekly) or {} do
			if not quest.Claimed and quest.Progress >= quest.Goal then
				return true
			end
		end
		return false
	end

	function rebuild()
		for _, child in scroll:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		weeklyHeader = nil
		if not state then
			return
		end
		tabs.SetBadge("story", storyClaimable())
		tabs.SetBadge("weekly", weeklyClaimable())
		local order = 0

		if activeTab == "story" then
			order += 1
			local story = state.Story
			addHeader(order, `Story  -  step {math.min(story.Step, story.Total)}/{story.Total}`, Theme.Colors.Secondary)
			order += 1
			if story.Done then
				addNote(order, "All story missions complete. Great job!", Theme.Colors.Success)
			else
				addCard(order, story.Title, story.Progress, story.Goal, story.Coins, story.Gems, false, function()
					claimRemote:FireServer("S")
				end)
				if story.NextTitle then
					order += 1
					addNote(order, `Next: {story.NextTitle}`)
				end
			end
		else
			order += 1
			weeklyHeader = addHeader(order, "", Theme.Colors.Accent)
			local claimedCount = 0
			for i, quest in state.Weekly do
				order += 1
				if quest.Claimed then
					claimedCount += 1
				end
				addCard(order, quest.Title, quest.Progress, quest.Goal, quest.Coins, quest.Gems, quest.Claimed, function()
					claimRemote:FireServer("W", i)
				end)
			end
			order += 1
			addNote(order, if state.WeeklyBonusClaimed then "Weekly bonus claimed" else `Claim all 3 weekly quests for +{state.WeeklyBonusGems} gems  ({claimedCount}/3)`)
		end
	end

	local function updateTimer()
		if weeklyHeader and state then
			local left = state.SecondsLeft - (os.clock() - stateTime)
			weeklyHeader.Text = `Weekly  -  resets in {formatTime(left)}`
		end
	end

	stateRemote.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" or type(data.Weekly) ~= "table" or type(data.Story) ~= "table" then
			return
		end
		state = data
		stateTime = os.clock()
		local count = tonumber(data.Claimable) or 0
		toggle.Text = if count > 0 then `Missions ({count})` else "Missions"
		rebuild()
		updateTimer()
	end)

	task.spawn(function()
		while true do
			task.wait(30)
			if panel.Visible then
				updateTimer()
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)

	requestRemote:FireServer()
end

return MissionUI
'@
Replace-IfOld 'src/client/MissionUI.luau' $missionUi 'local CARD_HEIGHT = 80' 'MissionUI (change10)'

# =====================================================================
# 2) Facilities screen
# =====================================================================
$facilityUi = @'
--!nonstrict
-- FacilityUI (change10): "Facilities" panel, ab UIKit design system se. Numbers server se; client sirf dikhata hai.
-- Collect All = Success. Har facility: stored bar (bhar jaye to hara), Build / Upgrade (kharcha + wajah), Locked (kis house se khulta hai).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Facilities = require(ReplicatedStorage.Shared.Facilities)
local Progression = require(ReplicatedStorage.Shared.Progression)
local UIKit = require(script.Parent.UIKit)

local FacilityUI = {}

local ROW_HEIGHT = 112
local GAP = Theme.Space.S

local function fmt(n: number): string
	local s = tostring(math.floor(n or 0))
	local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (r:gsub("^,", ""))
end

local function rate(n: number): string
	if n >= 10 then
		return fmt(n)
	end
	return string.format("%.1f", n)
end

function FacilityUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("FacilityState")
	local requestRemote = remotes:WaitForChild("FacilityRequest")
	local actionRemote = remotes:WaitForChild("FacilityAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullFacilities"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "FacilitiesToggle", Text = "Facilities", Variant = "Primary" })

	-- Panel ki unchai screen ke hisaab se: lambi list scroll hoti hai
	local panelHeight = math.min(560, 118 + #Facilities.List * (ROW_HEIGHT + GAP))
	local panel, content = UIKit.Panel(gui, {
		Name = "FacilityPanel",
		Title = "Facilities",
		Size = UDim2.fromOffset(440, panelHeight),
	})

	local coinsLabel = UIKit.Text(panel, "Coins: 0", "Currency", Theme.Colors.Accent)
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -52, 0, 14)
	coinsLabel.Size = UDim2.fromOffset(150, 24)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local busyUntil = 0
	local collectBtn = UIKit.Button(content, {
		Name = "CollectAll",
		Text = "Collect All",
		Variant = "Success",
		Size = UDim2.new(1, 0, 0, 44),
		OnClick = function()
			if os.clock() < busyUntil then
				return
			end
			busyUntil = os.clock() + 0.4
			actionRemote:FireServer("Collect")
		end,
	})
	local collectKey = ""

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 44 + GAP)
	list.Size = UDim2.new(1, 0, 1, -(44 + GAP))
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows = {}
	for i, def in Facilities.List do
		local card = UIKit.Card(list, { Name = "Row_" .. def.Id, Height = ROW_HEIGHT, LayoutOrder = i })

		local name = UIKit.Text(card, def.Name, "Item")
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -118, 0, 22)

		local desc = UIKit.Text(card, def.Desc, "Desc", Theme.Colors.Muted)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(1, -118, 0, 16)

		local making = UIKit.Text(card, "", "Sub", Theme.Colors.Success)
		making.Position = UDim2.fromOffset(12, 46)
		making.Size = UDim2.new(1, -118, 0, 18)

		local note = UIKit.Text(card, "", "Desc", Theme.Colors.Muted)
		note.Position = UDim2.fromOffset(12, 64)
		note.Size = UDim2.new(1, -118, 0, 16)

		local bar = UIKit.ProgressBar(card, { Height = 8 })
		bar.Frame.Position = UDim2.fromOffset(12, 92)
		bar.Frame.Size = UDim2.new(1, -124, 0, 8)

		local buy = UIKit.Button(card, {
			Name = "Buy",
			Text = "Build",
			Variant = "Upgrade",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(92, 64),
			OnClick = function()
				actionRemote:FireServer("Upgrade", def.Id)
			end,
		})

		rows[def.Id] = { card = card, name = name, making = making, note = note, bar = bar, buy = buy, key = "" }
	end

	-- Buy button: UIKit ko sirf halat badalne par chhuo (render har second chalta hai, warna tween baar baar chalta)
	local function setBuy(r, key: string, text: string, enabled: boolean, reason: string?, locked: boolean?)
		if r.key == key then
			return
		end
		r.key = key
		if locked then
			UIKit.SetLocked(r.buy, reason)
			return
		end
		UIKit.SetLocked(r.buy, nil)
		r.buy.Text = text
		UIKit.SetEnabled(r.buy, enabled, reason)
	end

	local state = nil
	local receivedAt = 0

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	-- Server har ~4 sec bhejta hai; beech me yahan estimate (cap tak)
	local function estimate(item)
		local elapsed = math.max(0, os.clock() - receivedAt)
		return math.min(item.Cap, item.Stored + item.Rate * elapsed)
	end

	local function render()
		local coins = currentCoins()
		coinsLabel.Text = `Coins: {fmt(coins)}`
		if not state then
			return
		end
		local mult = player:GetAttribute("TotalMultiplier") or 1
		local totalStored = 0

		for _, item in state.List do
			local def = Facilities.ById[item.Id]
			local r = rows[item.Id]
			if def and r then
				local stored = estimate(item)
				totalStored += stored
				local lv = def.Levels[item.Level]
				local nextLv = def.Levels[item.Level + 1]

				if item.Level > 0 then
					r.name.Text = `{def.Name}: {lv.Name}  ({item.Level}/{Facilities.MaxLevel})`
					r.making.Text = `Makes +{rate(item.Rate * mult)} coins/s`
					r.note.Text = `Stored {fmt(stored * mult)} / {fmt(item.Cap * mult)}`
					if nextLv then
						r.note.Text = `{r.note.Text}   Next: {nextLv.Name}`
					end
				else
					r.name.Text = `{def.Name}  (not built)`
					r.making.Text = "Build it to start making coins."
					if item.Locked then
						r.note.Text = `Needs a {Progression.LevelDef(def.UnlockHouse).Name} first.`
					elseif nextLv then
						r.note.Text = `First: {nextLv.Name} (+{rate(nextLv.Rate * mult)}/s)`
					end
				end

				r.bar.Set(if item.Cap > 0 then stored else 0, math.max(1, item.Cap), "")

				if not nextLv then
					setBuy(r, "max", "MAX", false, "Already at max level")
				elseif item.Level == 0 and item.Locked then
					local house = Progression.LevelDef(def.UnlockHouse).Name
					setBuy(r, "locked", "Locked", false, `Needs a {house} first`, true)
				elseif coins >= nextLv.Cost then
					local verb = if item.Level == 0 then "Build" else "Upgrade"
					setBuy(r, "ok" .. verb .. nextLv.Cost, `{verb}\n{fmt(nextLv.Cost)}`, true, nil)
				else
					setBuy(r, "need" .. nextLv.Cost .. coins, `Need\n{fmt(nextLv.Cost)}`, false, `Need {fmt(nextLv.Cost - coins)} more coins (you have {fmt(coins)})`)
				end
			end
		end

		local shown = math.floor(totalStored * mult)
		local key = if shown >= 1 then "ready" else "empty"
		if shown >= 1 then
			collectBtn.Text = `Collect All  (about {fmt(shown)} coins)`
		else
			collectBtn.Text = "Nothing to collect yet"
		end
		if key ~= collectKey then
			collectKey = key
			UIKit.SetEnabled(collectBtn, shown >= 1, "Nothing stored yet - your buildings are still making coins")
		end
	end

	local function flash(id)
		local r = rows[id]
		if r then
			r.card.BackgroundColor3 = Theme.Colors.Success
			UIKit.Tween(r.card, { BackgroundColor3 = Theme.Colors.SurfaceAlt }, 0.6)
		end
	end

	local lastLevels = nil
	stateRemote.OnClientEvent:Connect(function(newState)
		if type(newState) ~= "table" or type(newState.List) ~= "table" then
			return
		end
		state = newState
		receivedAt = os.clock()
		local levels = {}
		for _, item in newState.List do
			levels[item.Id] = item.Level
			if lastLevels and item.Level > (lastLevels[item.Id] or 0) then
				flash(item.Id)
			end
		end
		lastLevels = levels
		render()
	end)

	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(render)
		render()
	end)

	-- Panel khula ho to har second bar/estimate update
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Visible then
				render()
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)

	render()
	requestRemote:FireServer()
end

return FacilityUI
'@
Replace-IfOld 'src/client/FacilityUI.luau' $facilityUi 'local ROW_HEIGHT = 112' 'FacilityUI (change10)'

# =====================================================================
# 3) Version + docs
# =====================================================================
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = 'Version = "0.45.0"'; New = 'Version = "0.46.0"'; Done = 'Version = "0.46.0"' }
)

Patch-ProjectFile 'docs/UI_DESIGN_SYSTEM.md' @(
    @{ Label = 'screens done'
       Old = @'
Ho chuke: Upgrades, Settings, Shop, Skills. Baaki: Missions, Gear, Bank, Store, Facilities.
'@
       New = @'
Ho chuke: Upgrades, Settings, Shop, Skills, Missions, Facilities. Baaki: Gear, Bank, Store.
'@
       Done = 'Ho chuke: Upgrades, Settings, Shop, Skills, Missions, Facilities.' }
)

$docRow = @'
| 40 | change10.ps1 | Missions + Facilities on UIKit (Module 48): Story / Weekly tabs with claim badge, Facilities stored bars, Build / Upgrade / Locked / Need states with reasons |
| 41 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap row'
       Old = '| 40 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |'
       New = $docRow.TrimEnd()
       Done = 'Missions + Facilities on UIKit (Module 48)' }
)

Write-Host ""
Ok "change10 (Missions + Facilities on UIKit) tayyar. Rojo chalao: rojo serve, phir Studio me Connect."
Info "Test: Missions me Story / Weekly tab. Facilities me Build / Need / Locked button aur Collect All."