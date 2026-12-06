--!nonstrict
-- WorldUI (change28): "Map" panel (teleport), NPC dialogue box, golden stars chhupana, building se panel kholna.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local World = require(ReplicatedStorage.Shared.World)
local Unlocks = require(ReplicatedStorage.Shared.Unlocks)
local Progression = require(ReplicatedStorage.Shared.Progression)

local WorldUI = {}

local DARK = Color3.fromRGB(20, 20, 20)
local ROW_HEIGHT = 50

-- Building se kholne wale panels
local PANELS = {
	Bank = { gui = "HousefullBank", panel = "BankPanel" },
	Facilities = { gui = "HousefullFacilities", panel = "FacilityPanel" },
	Upgrades = { gui = "HousefullUpgrades", panel = "UpgradePanel" },
}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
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

function WorldUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("WorldState")
	local requestRemote = remotes:WaitForChild("WorldRequest")
	local actionRemote = remotes:WaitForChild("WorldAction")
	local dialogueRemote = remotes:WaitForChild("WorldDialogue")
	local openRemote = remotes:WaitForChild("WorldOpen")
	local playerGui = player:WaitForChild("PlayerGui")

	-- ---------- Map panel ----------
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullWorld"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = playerGui

	-- MenuBar is button ko apni bar me le jayega (Unlocks ye button Sunny Market unlock hone tak chhupata hai)
	local toggle = Instance.new("TextButton")
	toggle.Text = "Map"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = DARK
	toggle.BackgroundColor3 = Color3.fromRGB(150, 220, 170)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local entries = {
		{ Id = "Home", Name = "My House", Sub = "Go back to your plot" },
		{ Id = "Town", Name = "Town Center", Sub = "Jobs, coins and the coin pad" },
	}
	for _, zone in World.Zones do
		table.insert(entries, { Id = zone.Id, Name = zone.Name, Sub = zone.Desc, Zone = zone })
	end

	local panel = Instance.new("Frame")
	panel.Name = "WorldPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(400, 96 + #entries * (ROW_HEIGHT + 6) + 8)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Map", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.5, 0, 0, 30)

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

	local stats = label(panel, "", 13, Theme.Colors.Accent)
	stats.Position = UDim2.fromOffset(16, 50)
	stats.Size = UDim2.new(1, -32, 0, 20)

	local rows = {}
	for i, entry in entries do
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(12, 78 + (i - 1) * (ROW_HEIGHT + 6))
		row.Size = UDim2.new(1, -24, 0, ROW_HEIGHT)
		row.BackgroundColor3 = Theme.Colors.PanelAlt
		row.Parent = panel
		corner(row, 10)

		local name = label(row, entry.Name, 15, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -100, 0, 20)

		local sub = label(row, entry.Sub, 12, Theme.Colors.Muted, Theme.Font.Regular)
		sub.Position = UDim2.fromOffset(12, 27)
		sub.Size = UDim2.new(1, -100, 0, 18)

		local go = Instance.new("TextButton")
		go.AnchorPoint = Vector2.new(1, 0.5)
		go.Position = UDim2.new(1, -8, 0.5, 0)
		go.Size = UDim2.fromOffset(76, 36)
		go.Text = "Go"
		go.Font = Theme.Font.Bold
		go.TextSize = 14
		go.TextColor3 = DARK
		go.Parent = row
		corner(go, 8)

		local busyUntil = 0
		go.Activated:Connect(function()
			if os.clock() < busyUntil then
				return
			end
			busyUntil = os.clock() + 1.5
			actionRemote:FireServer("Go", entry.Id)
			panel.Visible = false
		end)

		rows[entry.Id] = { sub = sub, go = go, entry = entry }
	end

	local state = nil

	local function zoneOpen(zone): boolean
		return Unlocks.UnlockAll or player:GetAttribute("Unlocked_" .. zone.Unlock) == true
	end

	local function render()
		for _, r in rows do
			local zone = r.entry.Zone
			if zone then
				if zoneOpen(zone) then
					local found = state and state.Zones[zone.Id]
					r.sub.Text = found and zone.Desc or `{zone.Desc} (not visited yet)`
					r.sub.TextColor3 = Theme.Colors.Muted
					r.go.Text = "Go"
					setEnabled(r.go, true, Theme.Colors.Good)
				else
					local def = Unlocks.ById[zone.Unlock]
					local need = def and `Locked: {def.Minutes} min of play + {Progression.LevelDef(def.House).Name} house` or "Locked"
					r.sub.Text = need
					r.sub.TextColor3 = Theme.Colors.Bad
					r.go.Text = "Locked"
					setEnabled(r.go, false, Theme.Colors.Good)
				end
			else
				setEnabled(r.go, true, Theme.Colors.Good)
			end
		end
		if state then
			local stars, zones = 0, 0
			for _ in state.Stars do
				stars += 1
			end
			for _ in state.Zones do
				zones += 1
			end
			stats.Text = `Golden stars: {stars}/{state.TotalStars}    Areas found: {zones}/{#World.Zones}`
		else
			stats.Text = ""
		end
	end

	-- ---------- Golden stars: jo mil chuke unhe chhupao ----------
	local function applyStar(part)
		local id = part:GetAttribute("StarId")
		local found = state ~= nil and id ~= nil and state.Stars[id] == true
		part.LocalTransparencyModifier = found and 1 or 0
		for _, child in part:GetChildren() do
			if child:IsA("Light") then
				child.Enabled = not found
			end
		end
	end

	local function applyAllStars()
		for _, part in CollectionService:GetTagged("WorldStar") do
			applyStar(part)
		end
	end
	CollectionService:GetInstanceAddedSignal("WorldStar"):Connect(applyStar)

	stateRemote.OnClientEvent:Connect(function(newState)
		if type(newState) ~= "table" or type(newState.Zones) ~= "table" or type(newState.Stars) ~= "table" then
			return
		end
		state = newState
		render()
		applyAllStars()
	end)

	-- Unlock attributes badlen to rows update
	for _, zone in World.Zones do
		player:GetAttributeChangedSignal("Unlocked_" .. zone.Unlock):Connect(render)
	end

	-- ---------- Building se panel kholna ----------
	openRemote.OnClientEvent:Connect(function(name)
		local info = type(name) == "string" and PANELS[name] or nil
		local g = info and playerGui:FindFirstChild(info.gui)
		local target = g and g:FindFirstChild(info.panel)
		if target then
			target.Visible = true -- MenuBar baqi panels khud band kar deta hai
		end
	end)

	-- ---------- NPC dialogue ----------
	local dialogueGui = Instance.new("ScreenGui")
	dialogueGui.Name = "HousefullDialogue"
	dialogueGui.ResetOnSpawn = false
	dialogueGui.DisplayOrder = 8
	dialogueGui.Parent = playerGui

	local box = Instance.new("TextButton")
	box.Name = "NoPolish" -- hover/scale effect nahi chahiye
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, -130)
	box.Size = UDim2.fromOffset(420, 112)
	box.BackgroundColor3 = Theme.Colors.Panel
	box.BackgroundTransparency = 0.05
	box.Text = ""
	box.AutoButtonColor = false
	box.Visible = false
	box.Parent = dialogueGui
	corner(box, 12)

	local npcName = label(box, "", 16, Theme.Colors.Accent, Theme.Font.Black)
	npcName.Position = UDim2.fromOffset(14, 8)
	npcName.Size = UDim2.new(1, -90, 0, 22)

	local counter = label(box, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
	counter.TextXAlignment = Enum.TextXAlignment.Right
	counter.Position = UDim2.new(1, -74, 0, 10)
	counter.Size = UDim2.fromOffset(60, 18)

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Font = Theme.Font.Regular
	text.TextSize = 16
	text.TextColor3 = Theme.Colors.Text
	text.Position = UDim2.fromOffset(14, 34)
	text.Size = UDim2.new(1, -28, 0, 52)
	text.Parent = box

	local hint = label(box, "Press E to hear more, or tap to close", 11, Theme.Colors.Muted, Theme.Font.Regular)
	hint.Position = UDim2.new(0, 14, 1, -22)
	hint.Size = UDim2.new(1, -28, 0, 16)

	local token = 0
	local function hideDialogue()
		token += 1
		box.Visible = false
	end

	dialogueRemote.OnClientEvent:Connect(function(d)
		if type(d) ~= "table" or type(d.Text) ~= "string" then
			return
		end
		token += 1
		local mine = token
		npcName.Text = tostring(d.Name or "")
		counter.Text = `{d.Index or 1}/{d.Total or 1}`
		text.Text = d.Text
		box.Visible = true
		task.delay(9, function()
			if token == mine then
				box.Visible = false
			end
		end)
	end)
	box.Activated:Connect(hideDialogue)

	-- ---------- Panel wiring ----------
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
			render()
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	render()
	requestRemote:FireServer()
end

return WorldUI