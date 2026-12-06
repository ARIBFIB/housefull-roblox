--!nonstrict
-- UnlockUI (change27): locked menu buttons chhupata hai + "Next unlock" hint. Hint par tap = poori list.
-- Menu button wahi pehla TextButton hai jo MenuBar bhi uthata hai, isliye MenuBar se pehle ya baad dono chalta hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Unlocks = require(ReplicatedStorage.Shared.Unlocks)
local Progression = require(ReplicatedStorage.Shared.Progression)

local UnlockUI = {}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function formatTime(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then
		return `{sec // 3600}h {(sec % 3600) // 60}m`
	elseif sec >= 60 then
		return `{sec // 60}m {sec % 60}s`
	end
	return `{sec}s`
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

-- "1m 20s of play + Cozy Home house"
local function needText(def, secs: number, needHouse: boolean): string
	local parts = {}
	if secs > 0 then
		table.insert(parts, `{formatTime(secs)} of play`)
	end
	if needHouse then
		table.insert(parts, `{Progression.LevelDef(def.House).Name} house`)
	end
	if #parts == 0 then
		return "Ready!"
	end
	return table.concat(parts, " + ")
end

function UnlockUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("UnlockState")
	local requestRemote = remotes:WaitForChild("UnlockRequest")
	local playerGui = player:WaitForChild("PlayerGui")

	-- Menu toggle buttons (pehla direct TextButton, jaise MenuBar leta hai)
	local toggles = {}
	for _, def in Unlocks.List do
		local g = def.Gui and playerGui:WaitForChild(def.Gui, 10)
		local toggle = g and g:FindFirstChildOfClass("TextButton")
		if toggle then
			toggles[def.Id] = toggle
			toggle.Visible = Unlocks.UnlockAll -- state aane tak chhupa
		end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullUnlocks"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = playerGui

	local pill = Instance.new("TextButton")
	pill.Name = "NextUnlock"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 8)
	pill.Size = UDim2.fromOffset(300, 48)
	pill.BackgroundColor3 = Theme.Colors.Panel
	pill.BackgroundTransparency = 0.1
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.Visible = false
	pill.Parent = gui
	corner(pill, 10)

	local nameLabel = label(pill, "", 14, Theme.Colors.Text)
	nameLabel.Position = UDim2.fromOffset(10, 4)
	nameLabel.Size = UDim2.new(1, -20, 0, 18)

	local infoLabel = label(pill, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
	infoLabel.Position = UDim2.fromOffset(10, 22)
	infoLabel.Size = UDim2.new(1, -20, 0, 16)

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.new(0, 10, 1, -8)
	barBack.Size = UDim2.new(1, -20, 0, 4)
	barBack.BackgroundColor3 = Theme.Colors.PanelAlt
	barBack.Parent = pill
	corner(barBack, 2)
	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Theme.Colors.Accent
	barFill.Parent = barBack
	corner(barFill, 2)

	-- Poori list (pill par tap)
	local list = Instance.new("Frame")
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.new(0.5, 0, 0, 62)
	list.Size = UDim2.fromOffset(300, 16 + #Unlocks.List * 40)
	list.BackgroundColor3 = Theme.Colors.Panel
	list.BackgroundTransparency = 0.05
	list.Visible = false
	list.Parent = gui
	corner(list, 10)

	local rows = {}
	for i, def in Unlocks.List do
		local name = label(list, def.Name, 13, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(12, 8 + (i - 1) * 40)
		name.Size = UDim2.new(1, -24, 0, 18)
		local info = label(list, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
		info.Position = UDim2.fromOffset(12, 25 + (i - 1) * 40)
		info.Size = UDim2.new(1, -24, 0, 16)
		rows[def.Id] = { name = name, info = info }
	end

	local state = nil
	local receivedAt = 0

	local function isOpen(id: string): boolean
		return Unlocks.UnlockAll or (state ~= nil and state.Done[id] == true)
	end

	local function render()
		if not state then
			return
		end
		local play = state.Playtime + math.max(0, os.clock() - receivedAt)
		local house = state.House
		local nextDef = nil

		for _, def in Unlocks.List do
			local open = isOpen(def.Id)
			local toggle = toggles[def.Id]
			if toggle then
				toggle.Visible = open
				if not open and toggle.Parent and toggle.Parent:IsA("ScreenGui") then
					local panel = toggle.Parent:FindFirstChildWhichIsA("Frame")
					if panel then
						panel.Visible = false
					end
				end
			end
			if not open and not nextDef then
				nextDef = def
			end

			local r = rows[def.Id]
			if open then
				r.name.TextColor3 = Theme.Colors.Good
				r.info.Text = "Unlocked"
				r.info.TextColor3 = Theme.Colors.Good
			else
				local secs, needHouse = Unlocks.Remaining(def, play, house)
				r.name.TextColor3 = Theme.Colors.Text
				r.info.Text = needText(def, secs, needHouse)
				r.info.TextColor3 = Theme.Colors.Muted
			end
		end

		if not nextDef then
			pill.Visible = false
			list.Visible = false
			return
		end
		pill.Visible = true
		local secs, needHouse = Unlocks.Remaining(nextDef, play, house)
		nameLabel.Text = `Next unlock: {nextDef.Name}`
		infoLabel.Text = needText(nextDef, secs, needHouse)
		local fraction = math.clamp(play / (nextDef.Minutes * 60), 0, 1)
		TweenService:Create(barFill, TweenInfo.new(0.5), { Size = UDim2.fromScale(fraction, 1) }):Play()
	end

	stateRemote.OnClientEvent:Connect(function(newState)
		if type(newState) ~= "table" or type(newState.Done) ~= "table" then
			return
		end
		state = newState
		receivedAt = os.clock()
		render()
	end)

	pill.Activated:Connect(function()
		list.Visible = not list.Visible
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			render()
		end
	end)

	-- Fail-open: server se state na aaye to buttons wapas dikha do
	task.delay(15, function()
		if not state then
			for _, toggle in toggles do
				toggle.Visible = true
			end
			warn("[UnlockUI] server se state nahi aayi - sab buttons dikha diye")
		end
	end)

	requestRemote:FireServer()
end

return UnlockUI