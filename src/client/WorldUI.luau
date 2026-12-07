--!nonstrict
-- WorldUI (change28, change11 me bada): Map panel region ke hisaab se (rang, requirements, "visited" halat),
-- area banner (kaunsi jagah me aaye), NPC dialogue, golden stars chhupana, building se panel kholna.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local World = require(ReplicatedStorage.Shared.World)
local Regions = require(ReplicatedStorage.Shared.Regions)
local Unlocks = require(ReplicatedStorage.Shared.Unlocks)
local Progression = require(ReplicatedStorage.Shared.Progression)

local WorldUI = {}

local DARK = Color3.fromRGB(20, 20, 20)
local ROW_HEIGHT = 50
local ZONE_ROW_HEIGHT = 74

-- Building se kholne wale panels. panel nahi diya to us gui ka pehla Frame (MenuBar jaisa).
local PANELS = {
	Map = { gui = "HousefullWorld", panel = "WorldPanel" },
	Bank = { gui = "HousefullBank", panel = "BankPanel" },
	Facilities = { gui = "HousefullFacilities", panel = "FacilityPanel" },
	Upgrades = { gui = "HousefullUpgrades", panel = "UpgradePanel" },
	Pets = { gui = "HousefullPets" },
	Fusion = { gui = "HousefullFusion", panel = "FusionPanel" },
	Equipment = { gui = "HousefullEquipment", panel = "EquipPanel" },
	Skills = { gui = "HousefullSkills", panel = "SkillPanel" },
	Spin = { gui = "HousefullSpin", panel = "SpinPanel" },
	Missions = { gui = "HousefullMissions", panel = "MissionPanel" },
	Decor = { gui = "HousefullDecor", panel = "DecorPanel" },
	Titles = { gui = "HousefullTitles", panel = "TitlesPanel" },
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
	local unlockRemote = remotes:WaitForChild("UnlockState")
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

	local panel = Instance.new("Frame")
	panel.Name = "WorldPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(430, 540)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	-- Phone par chhota ho jaye
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(view.X / 470, view.Y / 580), 0.5, 1)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "World Map", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.6, 0, 0, 30)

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
	stats.Position = UDim2.fromOffset(16, 46)
	stats.Size = UDim2.new(1, -32, 0, 20)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(10, 72)
	scroll.Size = UDim2.new(1, -20, 1, -82)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = scroll

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- Section header (region ka naam, rang wali patti, "found n/m")
	local function header(text: string, blurb: string, accent: Color3)
		local head = Instance.new("Frame")
		head.LayoutOrder = nextOrder()
		head.Size = UDim2.new(1, -8, 0, 38)
		head.BackgroundTransparency = 1
		head.Parent = scroll

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 4, 1, -6)
		bar.Position = UDim2.fromOffset(0, 3)
		bar.BackgroundColor3 = accent
		bar.BorderSizePixel = 0
		bar.Parent = head
		corner(bar, 2)

		local name = label(head, text, 16, accent, Theme.Font.Black)
		name.Position = UDim2.fromOffset(12, 2)
		name.Size = UDim2.new(1, -90, 0, 20)

		local sub = label(head, blurb, 11, Theme.Colors.Muted, Theme.Font.Regular)
		sub.Position = UDim2.fromOffset(12, 21)
		sub.Size = UDim2.new(1, -90, 0, 14)

		local count = label(head, "", 12, Theme.Colors.Muted, Theme.Font.Bold)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.new(1, 0, 0, 4)
		count.Size = UDim2.fromOffset(80, 18)
		return count
	end

	local function makeRow(height: number, accent: Color3?)
		local row = Instance.new("Frame")
		row.LayoutOrder = nextOrder()
		row.Size = UDim2.new(1, -8, 0, height)
		row.BackgroundColor3 = Theme.Colors.PanelAlt
		row.Parent = scroll
		corner(row, 10)
		if accent then
			local edge = Instance.new("Frame")
			edge.Size = UDim2.new(0, 4, 1, -16)
			edge.Position = UDim2.fromOffset(0, 8)
			edge.BackgroundColor3 = accent
			edge.BorderSizePixel = 0
			edge.Parent = row
			corner(edge, 2)
		end
		return row
	end

	local function goButton(row, entryId: string)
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
			if not go.Active or os.clock() < busyUntil then
				return
			end
			busyUntil = os.clock() + 1.5
			actionRemote:FireServer("Go", entryId)
			panel.Visible = false
		end)
		return go
	end

	-- Hub: Home + Town
	header(Regions.Hub.Name, "Start here. Home and town are always open.", Regions.Hub.Accent)
	for _, entry in {
		{ Id = "Home", Name = "My House", Sub = "Go back to your plot" },
		{ Id = "Town", Name = "Town Center", Sub = Regions.Hub.Desc },
	} do
		local row = makeRow(ROW_HEIGHT, Regions.Hub.Accent)
		local name = label(row, entry.Name, 15, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(14, 6)
		name.Size = UDim2.new(1, -110, 0, 20)
		local sub = label(row, entry.Sub, 12, Theme.Colors.Muted, Theme.Font.Regular)
		sub.Position = UDim2.fromOffset(14, 27)
		sub.Size = UDim2.new(1, -110, 0, 18)
		local go = goButton(row, entry.Id)
		setEnabled(go, true, Theme.Colors.Good)
	end

	-- Daily errand (change1, WorldActivities): aaj ka chhota kaam
	local errandAccent = Color3.fromRGB(255, 205, 90)
	header("Daily Errand", "A small trip between towns for coins.", errandAccent)
	local errandRow = makeRow(ROW_HEIGHT, errandAccent)
	local errandName = label(errandRow, "Today's Errand", 15, Theme.Colors.Text)
	errandName.Position = UDim2.fromOffset(14, 6)
	errandName.Size = UDim2.new(1, -24, 0, 20)
	local errandSub = label(errandRow, "Talk to a townsperson to start.", 12, Theme.Colors.Muted, Theme.Font.Regular)
	errandSub.Position = UDim2.fromOffset(14, 27)
	errandSub.Size = UDim2.new(1, -24, 0, 18)

	-- Regions + zones (data Regions.luau / World.luau se)
	local regionCounts = {} -- [regionId] = count label
	local zoneRows = {} -- [zoneId] = { zone, sub, hint, go }
	for _, region in Regions.List do
		regionCounts[region.Id] = header(region.Name, region.Blurb, region.Accent)
		for _, zoneId in region.Zones do
			local zone = World.ZoneById[zoneId]
			if zone then
				local info = Regions.Info[zoneId]
				local accent = info and info.Accent or region.Accent
				local row = makeRow(ZONE_ROW_HEIGHT, accent)

				local name = label(row, `{zone.Name}  -  {info and info.Kind or "Area"}`, 15, Theme.Colors.Text)
				name.Position = UDim2.fromOffset(14, 5)
				name.Size = UDim2.new(1, -110, 0, 20)

				local sub = label(row, zone.Desc, 12, Theme.Colors.Muted, Theme.Font.Regular)
				sub.Position = UDim2.fromOffset(14, 27)
				sub.Size = UDim2.new(1, -110, 0, 18)

				local hint = label(row, info and table.concat(info.Highlights, "  -  ") or "", 11, accent, Theme.Font.Bold)
				hint.Position = UDim2.fromOffset(14, 48)
				hint.Size = UDim2.new(1, -110, 0, 16)

				local go = goButton(row, zone.Id)
				zoneRows[zone.Id] = { zone = zone, region = region, sub = sub, hint = hint, go = go }
			end
		end
	end

	local state = nil
	local unlockState = nil -- UnlockService ka state: { Playtime, House, Done }

	local function zoneOpen(zone): boolean
		return Unlocks.UnlockAll or player:GetAttribute("Unlocked_" .. zone.Unlock) == true
	end

	local function visited(zone): boolean
		return state ~= nil and state.Zones[zone.Id] == true
	end

	-- "Locked: Needs 12 min of play + Family House"
	local function requirementText(zone): string
		local def = Unlocks.ById[zone.Unlock]
		if not def then
			return "Locked"
		end
		local parts = {}
		local secs, houseShort = def.Minutes * 60, true
		if unlockState then
			secs, houseShort = Unlocks.Remaining(def, unlockState.Playtime, unlockState.House)
		end
		if secs > 0 then
			table.insert(parts, `{math.ceil(secs / 60)} more min of play`)
		end
		if houseShort then
			table.insert(parts, `{Progression.LevelDef(def.House).Name} house`)
		end
		if #parts == 0 then
			return "Locked: almost there..."
		end
		return "Locked: needs " .. table.concat(parts, " + ")
	end

	local function render()
		for _, r in zoneRows do
			local zone = r.zone
			if zoneOpen(zone) then
				if visited(zone) then
					r.sub.Text = zone.Desc
					r.sub.TextColor3 = Theme.Colors.Muted
					r.go.Text = "Go"
					setEnabled(r.go, true, Theme.Colors.Good)
				elseif World.FastTravelNeedsVisit then
					r.sub.Text = "Open! Walk there once to unlock fast travel."
					r.sub.TextColor3 = Theme.Colors.Accent
					r.go.Text = "Walk"
					setEnabled(r.go, false, Theme.Colors.Good)
				else
					r.sub.Text = `{zone.Desc} (not visited yet)`
					r.sub.TextColor3 = Theme.Colors.Muted
					r.go.Text = "Go"
					setEnabled(r.go, true, Theme.Colors.Good)
				end
			else
				r.sub.Text = requirementText(zone)
				r.sub.TextColor3 = Theme.Colors.Bad
				r.go.Text = "Locked"
				setEnabled(r.go, false, Theme.Colors.Good)
			end
		end

		for _, region in Regions.List do
			local found = 0
			for _, zoneId in region.Zones do
				local zone = World.ZoneById[zoneId]
				if zone and visited(zone) then
					found += 1
				end
			end
			regionCounts[region.Id].Text = `{found}/{#region.Zones} found`
		end

		if state then
			local stars, zones = 0, 0
			for _ in state.Stars do
				stars += 1
			end
			for _ in state.Zones do
				zones += 1
			end
			local secrets = 0
			if type(state.Secrets) == "table" then
				for _ in state.Secrets do
					secrets += 1
				end
			end
			stats.Text = `Stars {stars}/{state.TotalStars}   Areas {zones}/{#World.Zones}   Secrets {secrets}/{state.TotalSecrets or 0}`
			if type(state.Errand) == "string" then
				errandSub.Text = state.Errand
			end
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

	unlockRemote.OnClientEvent:Connect(function(s)
		if type(s) ~= "table" or type(s.Playtime) ~= "number" or type(s.House) ~= "number" then
			return
		end
		unlockState = s
		render()
	end)

	-- Unlock attributes badlen to rows update
	for _, zone in World.Zones do
		player:GetAttributeChangedSignal("Unlocked_" .. zone.Unlock):Connect(render)
	end

	-- ---------- Area banner: "Entering: Pet Meadow" ----------
	local areaGui = Instance.new("ScreenGui")
	areaGui.Name = "HousefullArea"
	areaGui.ResetOnSpawn = false
	areaGui.DisplayOrder = 5
	areaGui.Parent = playerGui

	local pill = Instance.new("Frame")
	pill.Name = "NoPolish"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 70)
	pill.Size = UDim2.fromOffset(280, 40)
	pill.BackgroundColor3 = Theme.Colors.Panel
	pill.BackgroundTransparency = 1
	pill.Visible = false
	pill.Parent = areaGui
	corner(pill, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Transparency = 1
	stroke.Parent = pill

	local areaText = Instance.new("TextLabel")
	areaText.BackgroundTransparency = 1
	areaText.Size = UDim2.fromScale(1, 1)
	areaText.Font = Theme.Font.Black
	areaText.TextSize = 18
	areaText.TextTransparency = 1
	areaText.Parent = pill

	local areaToken = 0
	local function showArea()
		local name = player:GetAttribute("Area")
		if type(name) ~= "string" or name == "" or name == "Roads" then
			return
		end
		local zoneId = player:GetAttribute("AreaZone")
		local accent = Regions.AccentOf(type(zoneId) == "string" and zoneId ~= "" and zoneId or nil)
		areaToken += 1
		local mine = areaToken
		areaText.Text = name
		areaText.TextColor3 = accent
		stroke.Color = accent
		pill.Visible = true
		local fadeIn = TweenInfo.new(0.25)
		TweenService:Create(pill, fadeIn, { BackgroundTransparency = 0.1 }):Play()
		TweenService:Create(stroke, fadeIn, { Transparency = 0 }):Play()
		TweenService:Create(areaText, fadeIn, { TextTransparency = 0 }):Play()
		task.delay(2.6, function()
			if areaToken ~= mine then
				return
			end
			local fadeOut = TweenInfo.new(0.5)
			TweenService:Create(pill, fadeOut, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(stroke, fadeOut, { Transparency = 1 }):Play()
			TweenService:Create(areaText, fadeOut, { TextTransparency = 1 }):Play()
			task.delay(0.55, function()
				if areaToken == mine then
					pill.Visible = false
				end
			end)
		end)
	end
	player:GetAttributeChangedSignal("Area"):Connect(showArea)

	-- ---------- Building se panel kholna ----------
	openRemote.OnClientEvent:Connect(function(name)
		local info = type(name) == "string" and PANELS[name] or nil
		local g = info and playerGui:FindFirstChild(info.gui)
		local target = g and ((info.panel and g:FindFirstChild(info.panel)) or g:FindFirstChildOfClass("Frame"))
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
		counter.Text = if d.Note then "" else `{d.Index or 1}/{d.Total or 1}`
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
