--!nonstrict
-- FacilityUI (change26): "Facilities" panel. Numbers server se; client sirf dikhata hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Facilities = require(ReplicatedStorage.Shared.Facilities)
local Progression = require(ReplicatedStorage.Shared.Progression)

local FacilityUI = {}

local DARK = Color3.fromRGB(20, 20, 20)
local ROW_HEIGHT = 112

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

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

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Theme.Font.Bold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function setEnabled(btn, enabled: boolean, color: Color3)
	btn.Active = enabled
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = enabled and color or Theme.Colors.Neutral
	btn.TextTransparency = enabled and 0 or 0.45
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

	-- MenuBar is button ko apni bar me le jayega
	local toggle = Instance.new("TextButton")
	toggle.Text = "Facilities"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = DARK
	toggle.BackgroundColor3 = Color3.fromRGB(255, 170, 110)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panelHeight = 118 + #Facilities.List * (ROW_HEIGHT + 8)
	local panel = Instance.new("Frame")
	panel.Name = "FacilityPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, panelHeight)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Facilities", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.5, 0, 0, 30)

	local coinsLabel = label(panel, "Coins: 0", 16, Theme.Colors.Accent)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.Position = UDim2.new(1, -60, 0, 14)
	coinsLabel.Size = UDim2.new(0.4, 0, 0, 24)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.Text = "X"
	close.Font = Theme.Font.Bold
	close.TextSize = 16
	close.TextColor3 = DARK
	close.BackgroundColor3 = Theme.Colors.Bad
	close.Parent = panel
	corner(close, 8)

	local collectBtn = Instance.new("TextButton")
	collectBtn.Position = UDim2.fromOffset(12, 54)
	collectBtn.Size = UDim2.new(1, -24, 0, 44)
	collectBtn.Font = Theme.Font.Bold
	collectBtn.TextSize = 16
	collectBtn.TextColor3 = DARK
	collectBtn.Text = "Collect All"
	collectBtn.Parent = panel
	corner(collectBtn, 8)

	local rows = {}
	for i, def in Facilities.List do
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(12, 106 + (i - 1) * (ROW_HEIGHT + 8))
		row.Size = UDim2.new(1, -24, 0, ROW_HEIGHT)
		row.BackgroundColor3 = Theme.Colors.PanelAlt
		row.Parent = panel
		corner(row, 10)

		local name = label(row, def.Name, 17, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -118, 0, 22)

		local desc = label(row, def.Desc, 12, Theme.Colors.Muted, Theme.Font.Regular)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(1, -118, 0, 16)

		local making = label(row, "", 13, Theme.Colors.Good)
		making.Position = UDim2.fromOffset(12, 46)
		making.Size = UDim2.new(1, -118, 0, 18)

		local note = label(row, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
		note.Position = UDim2.fromOffset(12, 64)
		note.Size = UDim2.new(1, -118, 0, 16)

		local barBack = Instance.new("Frame")
		barBack.Position = UDim2.fromOffset(12, 92)
		barBack.Size = UDim2.new(1, -124, 0, 8)
		barBack.BackgroundColor3 = Theme.Colors.Panel
		barBack.Parent = row
		corner(barBack, 4)

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = Theme.Colors.Accent
		barFill.Parent = barBack
		corner(barFill, 4)

		local buy = Instance.new("TextButton")
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.new(1, -10, 0.5, 0)
		buy.Size = UDim2.fromOffset(92, 64)
		buy.Font = Theme.Font.Bold
		buy.TextSize = 14
		buy.TextColor3 = DARK
		buy.Parent = row
		corner(buy, 8)
		buy.Activated:Connect(function()
			actionRemote:FireServer("Upgrade", def.Id)
		end)

		rows[def.Id] = { row = row, name = name, making = making, note = note, barFill = barFill, buy = buy }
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
				else
					r.name.Text = `{def.Name}  (not built)`
					r.making.Text = "Build it to start making coins."
				end

				if item.Level > 0 then
					r.note.Text = `Stored {fmt(stored * mult)} / {fmt(item.Cap * mult)}`
				elseif item.Locked then
					r.note.Text = `Needs a {Progression.LevelDef(def.UnlockHouse).Name} first.`
				elseif nextLv then
					r.note.Text = `First: {nextLv.Name} (+{rate(nextLv.Rate * mult)}/s)`
				end

				local fill = item.Cap > 0 and math.clamp(stored / item.Cap, 0, 1) or 0
				TweenService:Create(r.barFill, TweenInfo.new(0.5), { Size = UDim2.fromScale(fill, 1) }):Play()

				if not nextLv then
					r.buy.Text = "MAX"
					setEnabled(r.buy, false, Theme.Colors.Neutral)
				elseif item.Level == 0 and item.Locked then
					r.buy.Text = "Locked"
					setEnabled(r.buy, false, Theme.Colors.Good)
				elseif coins >= nextLv.Cost then
					r.buy.Text = `{item.Level == 0 and "Build" or "Upgrade"}\n{fmt(nextLv.Cost)}`
					setEnabled(r.buy, true, Theme.Colors.Good)
				else
					r.buy.Text = `Need\n{fmt(nextLv.Cost)}`
					setEnabled(r.buy, false, Theme.Colors.Bad)
				end

				if item.Level > 0 and nextLv then
					r.note.Text = `{r.note.Text}   Next: {nextLv.Name}`
				end
			end
		end

		local shown = math.floor(totalStored * mult)
		if shown >= 1 then
			collectBtn.Text = `Collect All  (about {fmt(shown)} coins)`
			setEnabled(collectBtn, true, Theme.Colors.Good)
		else
			collectBtn.Text = "Nothing to collect yet"
			setEnabled(collectBtn, false, Theme.Colors.Good)
		end
	end

	local function flash(id)
		local r = rows[id]
		if r then
			r.row.BackgroundColor3 = Theme.Colors.Good
			TweenService:Create(r.row, TweenInfo.new(0.6), { BackgroundColor3 = Theme.Colors.PanelAlt }):Play()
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

	local busyUntil = 0
	collectBtn.Activated:Connect(function()
		if os.clock() < busyUntil then
			return
		end
		busyUntil = os.clock() + 0.4
		actionRemote:FireServer("Collect")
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
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	render()
	requestRemote:FireServer()
end

return FacilityUI