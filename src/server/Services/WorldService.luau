--!nonstrict
-- WorldService (change28): open world banata hai aur uske rules chalata hai.
-- Data: data.World = { Zones = {[Id]=true}, Stars = {[Id]=true}, Talked = {[NpcId]=true} }
-- Zone check / star collect polling se hota hai (Touched par bharosa nahi), sab server par.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)
local UnlockService = require(script.Parent.UnlockService)
local WorldExpansion = require(script.Parent.WorldExpansion)
local WorldActivities = require(script.Parent.WorldActivities)

local WorldService = {}

local DataService
local PlotService
local remotes

local GY = World.GroundY
local lastGo = {} -- [Player] = os.clock()
local lastWarn = {} -- [Player] = os.clock()
local talkIndex = {} -- [Player] = { [NpcId] = number }

-- ---------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------
local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function save(player: Player)
	task.spawn(DataService.Save, player)
end

local function rootOf(player: Player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.World) ~= "table" then
		data.World = {}
	end
	local w = data.World
	for _, key in { "Zones", "Stars", "Talked", "Secrets", "Regions" } do
		if type(w[key]) ~= "table" then
			w[key] = {}
		end
	end
	for id in w.Zones do
		if not World.ZoneById[id] then
			w.Zones[id] = nil
		end
	end
	for id in w.Stars do
		if not World.StarById[id] then
			w.Stars[id] = nil
		end
	end
	for id in w.Talked do
		if not World.NpcById[id] then
			w.Talked[id] = nil
		end
	end
	return w, data
end

local function count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function push(player: Player)
	local w = record(player)
	if not w then
		return
	end
	local state = {
		Zones = table.clone(w.Zones),
		Stars = table.clone(w.Stars),
		TotalStars = #World.Stars,
	}
	WorldActivities.AddState(player, w, state)
	remotes.WorldState:FireClient(player, state)
end

-- ---------------------------------------------------------------
-- Building blocks
-- ---------------------------------------------------------------
local function make(parent, name: string, size: Vector3, cf, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- Zameen par rakha box (x, z = center, neeche ground par)
local function box(parent, name: string, w: number, h: number, d: number, x: number, z: number, color: Color3, material: Enum.Material?)
	return make(parent, name, Vector3.new(w, h, d), Vector3.new(x, GY + h / 2, z), color, material)
end

-- Khada cylinder (y = center)
local function vcyl(parent, name: string, diameter: number, height: number, x: number, y: number, z: number, color: Color3, material: Enum.Material?)
	return make(parent, name, Vector3.new(height, diameter, diameter), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
end

local function billboard(parent: BasePart, text: string, offsetY: number, widthPx: number?, color: Color3?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(widthPx or 220, 30)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 110
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
end

local function addPrompt(part: BasePart, action: string, object: string, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(callback)
end

local function openPanelFor(feature: string, panelName: string)
	return function(player: Player)
		if not UnlockService.IsUnlocked(player, feature) then
			notify(player, `{feature} can't be used yet. Keep playing to unlock it!`)
			return
		end
		remotes.WorldOpen:FireClient(player, panelName)
	end
end

-- ---------------------------------------------------------------
-- NPCs
-- ---------------------------------------------------------------
local function onTalk(player: Player, npc)
	local zone = World.ZoneById[npc.Zone]
	if not zone or not UnlockService.IsUnlocked(player, zone.Unlock) then
		return
	end
	local w = record(player)
	if not w then
		return
	end
	-- change1: daily errand (shuru / poora) ho to wahi bolo, normal kahani agli baar
	local note = WorldActivities.OnTalk(player, npc, w)
	if note then
		remotes.WorldDialogue:FireClient(player, { Name = npc.Name, Text = note, Note = true })
		push(player)
		save(player)
		return
	end
	talkIndex[player] = talkIndex[player] or {}
	local index = ((talkIndex[player][npc.Id] or 0) % #npc.Lines) + 1
	talkIndex[player][npc.Id] = index
	remotes.WorldDialogue:FireClient(player, { Name = npc.Name, Text = npc.Lines[index], Index = index, Total = #npc.Lines })

	if index == #npc.Lines and not w.Talked[npc.Id] then
		w.Talked[npc.Id] = true
		DataService.AddCoins(player, World.TalkReward, true)
		notify(player, `You heard all of {npc.Name}'s stories! +{World.TalkReward} coins`)
		save(player)
	end
end

local function buildNpc(parent: Instance, npc)
	local zone = World.ZoneById[npc.Zone]
	local model = Instance.new("Model")
	model.Name = "Npc_" .. npc.Id
	model.Parent = parent

	local skin = Color3.fromRGB(240, 200, 160)
	local pants = Color3.fromRGB(60, 65, 85)
	local pos = Vector3.new(npc.X, GY, npc.Z)
	-- Town ki taraf (north) dekhe
	local base = CFrame.lookAt(pos, Vector3.new(0, GY, 20))
	local function at(offset: Vector3)
		return base * CFrame.new(offset)
	end

	make(model, "LegL", Vector3.new(0.9, 2, 0.9), at(Vector3.new(-0.5, 1, 0)), pants)
	make(model, "LegR", Vector3.new(0.9, 2, 0.9), at(Vector3.new(0.5, 1, 0)), pants)
	local torso = make(model, "Torso", Vector3.new(2, 2, 1), at(Vector3.new(0, 3, 0)), npc.Shirt)
	make(model, "ArmL", Vector3.new(0.8, 2, 0.8), at(Vector3.new(-1.4, 3, 0)), npc.Shirt)
	make(model, "ArmR", Vector3.new(0.8, 2, 0.8), at(Vector3.new(1.4, 3, 0)), npc.Shirt)
	local head = make(model, "Head", Vector3.new(1.4, 1.4, 1.4), at(Vector3.new(0, 4.7, 0)), skin, nil, Enum.PartType.Ball)
	billboard(head, npc.Name, 2.2, 200, Color3.fromRGB(255, 220, 120))
	addPrompt(torso, "Talk", npc.Name, function(player)
		onTalk(player, npc)
	end)
	model.PrimaryPart = torso
	return model
end

-- ---------------------------------------------------------------
-- Zones
-- ---------------------------------------------------------------
local function stall(parent, x: number, z: number, color: Color3, title: string)
	local counter = box(parent, "StallCounter", 8, 3, 3, x, z, Color3.fromRGB(150, 110, 75), Enum.Material.WoodPlanks)
	box(parent, "StallPostL", 0.5, 6, 0.5, x - 3.8, z + 1.2, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
	box(parent, "StallPostR", 0.5, 6, 0.5, x + 3.8, z + 1.2, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
	make(parent, "Awning", Vector3.new(9.5, 0.5, 5), Vector3.new(x, GY + 6.25, z + 0.5), color)
	billboard(counter, title, 5.5, 180)
	return counter
end

local function buildMarket(zoneModel: Instance, zone)
	-- Bank
	local bank = box(zoneModel, "Bank", 22, 14, 14, -155, 160, Color3.fromRGB(120, 150, 190), Enum.Material.Concrete)
	make(zoneModel, "BankRoof", Vector3.new(24, 1, 16), Vector3.new(-155, GY + 14.5, 160), Color3.fromRGB(60, 75, 110))
	make(zoneModel, "BankDoor", Vector3.new(5, 8, 0.4), Vector3.new(-155, GY + 4, 152.8), Color3.fromRGB(80, 55, 40), Enum.Material.Wood)
	billboard(bank, "Bank", 10.5, 160, Color3.fromRGB(255, 220, 120))
	addPrompt(bank, "Open Bank", "Bank", openPanelFor("Bank", "Bank"))

	-- Clock tower (landmark)
	local tower = box(zoneModel, "ClockTower", 6, 30, 6, -130, 190, Color3.fromRGB(165, 95, 80), Enum.Material.Brick)
	box(zoneModel, "ClockCap", 8, 2, 8, -130, 190, Color3.fromRGB(110, 50, 45), Enum.Material.Slate).Position += Vector3.new(0, 31, 0)
	local face = make(zoneModel, "ClockFace", Vector3.new(4, 4, 0.4), Vector3.new(-130, GY + 24, 186.8), Color3.fromRGB(255, 250, 230), Enum.Material.Neon)
	billboard(face, "Clock Tower", 5, 180)
	tower.Name = "ClockTower"

	-- Stalls
	local upgradeCounter = stall(zoneModel, -160, 215, Color3.fromRGB(230, 90, 90), "Upgrade Stall")
	addPrompt(upgradeCounter, "Open Upgrades", "Upgrade Stall", openPanelFor("Upgrades", "Upgrades"))
	stall(zoneModel, -130, 215, Color3.fromRGB(240, 190, 60), "Guava Stall")
	stall(zoneModel, -100, 215, Color3.fromRGB(90, 170, 120), "Greens")
end

local function tree(parent, x: number, z: number)
	vcyl(parent, "Trunk", 1.6, 8, x, GY + 4, z, Color3.fromRGB(110, 80, 55), Enum.Material.Wood)
	make(parent, "Leaves", Vector3.new(9, 9, 9), Vector3.new(x, GY + 10, z), Color3.fromRGB(70, 140, 75), Enum.Material.Grass, Enum.PartType.Ball)
end

local function buildPark(zoneModel: Instance, zone)
	-- Pond
	local pond = vcyl(zoneModel, "Pond", 36, 0.4, 0, GY + 0.1, 190, Color3.fromRGB(60, 140, 220), Enum.Material.SmoothPlastic)
	pond.Transparency = 0.25

	-- Fountain (landmark)
	vcyl(zoneModel, "FountainBase", 12, 1.5, 0, GY + 0.75, 160, Color3.fromRGB(190, 190, 200), Enum.Material.Marble)
	vcyl(zoneModel, "FountainStem", 3, 4, 0, GY + 3.5, 160, Color3.fromRGB(190, 190, 200), Enum.Material.Marble)
	local water = make(zoneModel, "FountainWater", Vector3.new(4, 4, 4), Vector3.new(0, GY + 6.5, 160), Color3.fromRGB(150, 210, 255), Enum.Material.Neon, Enum.PartType.Ball)
	billboard(water, "Fountain Plaza", 4, 180)

	-- Trees
	for _, p in { { -40, 205 }, { -35, 230 }, { -10, 232 }, { 15, 235 }, { 38, 228 }, { 42, 200 }, { 40, 170 }, { -42, 172 }, { -38, 152 }, { 35, 150 } } do
		tree(zoneModel, p[1], p[2])
	end

	-- Benches
	for _, p in { { -24, 190 }, { 14, 214 } } do
		box(zoneModel, "BenchSeat", 6, 1, 2, p[1], p[2], Color3.fromRGB(150, 110, 75), Enum.Material.WoodPlanks).Position += Vector3.new(0, 1, 0)
		box(zoneModel, "BenchBack", 6, 2, 0.5, p[1], p[2] + 1, Color3.fromRGB(130, 95, 65), Enum.Material.WoodPlanks).Position += Vector3.new(0, 1.5, 0)
	end
end

local function buildWorkshop(zoneModel: Instance, zone)
	-- Facility Hall
	local hall = box(zoneModel, "FacilityHall", 30, 12, 16, 130, 215, Color3.fromRGB(230, 140, 60), Enum.Material.Metal)
	make(zoneModel, "HallRoof", Vector3.new(32, 1, 18), Vector3.new(130, GY + 12.5, 215), Color3.fromRGB(110, 70, 40), Enum.Material.Metal)
	make(zoneModel, "HallDoor", Vector3.new(8, 8, 0.4), Vector3.new(130, GY + 4, 206.8), Color3.fromRGB(70, 60, 55), Enum.Material.Metal)
	billboard(hall, "Facility Hall", 9.5, 180, Color3.fromRGB(255, 220, 120))
	addPrompt(hall, "Open Facilities", "Facility Hall", openPanelFor("Facilities", "Facilities"))

	-- Giant gear (landmark)
	local gx, gy, gz = 130, GY + 11, 175
	local wheel = make(zoneModel, "GearWheel", Vector3.new(2, 14, 14), CFrame.new(gx, gy, gz) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(120, 125, 135), Enum.Material.Metal, Enum.PartType.Cylinder)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		make(zoneModel, "GearTooth", Vector3.new(3, 3, 2), CFrame.new(gx, gy, gz) * CFrame.Angles(0, 0, angle) * CFrame.new(8, 0, 0), Color3.fromRGB(120, 125, 135), Enum.Material.Metal)
	end
	make(zoneModel, "GearHub", Vector3.new(2.4, 5, 5), CFrame.new(gx, gy, gz - 0.2) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 190, 60), Enum.Material.Neon, Enum.PartType.Cylinder)
	box(zoneModel, "GearPillar", 3, 4, 3, gx, gz, Color3.fromRGB(90, 90, 100), Enum.Material.Metal)
	zoneModel:FindFirstChild("GearPillar").Position = Vector3.new(gx, GY + 2, gz)
	billboard(wheel, "Giant Gear", 10, 180)

	-- Warehouses + crates
	box(zoneModel, "Warehouse", 14, 10, 12, 100, 160, Color3.fromRGB(135, 140, 150), Enum.Material.Metal)
	box(zoneModel, "Warehouse", 14, 10, 12, 160, 160, Color3.fromRGB(135, 140, 150), Enum.Material.Metal)
	for _, p in { { 150, 190 }, { 153.5, 190 }, { 151.7, 190 }, { 100, 225 }, { 103.5, 225 }, { 160, 225 } } do
		box(zoneModel, "Crate", 3, 3, 3, p[1], p[2], Color3.fromRGB(165, 120, 75), Enum.Material.WoodPlanks)
	end
end

-- change13 (Module 51): data se bante props. World.Props[zone.Id] ki har entry ek T (type) rakhti hai. Naya zone = sirf data, naya code nahi.
local function buildProps(zoneModel: Instance, zone)
	local props = World.Props and World.Props[zone.Id]
	if not props then
		return
	end
	local wood = Color3.fromRGB(110, 80, 55)
	for _, p in props do
		local kind = p.T
		if kind == "box" then
			local part = box(zoneModel, p.Name or "Prop", p.W, p.H, p.D, p.X, p.Z, p.Color, p.Mat)
			if p.Raise then
				part.Position += Vector3.new(0, p.Raise, 0)
			end
			if p.Alpha then
				part.Transparency = p.Alpha
			end
			if p.Label then
				billboard(part, p.Label, p.H / 2 + 3, 180)
			end
		elseif kind == "cyl" then
			local part = vcyl(zoneModel, p.Name or "Prop", p.Dia, p.H, p.X, GY + (p.Y or p.H / 2), p.Z, p.Color, p.Mat)
			if p.Label then
				billboard(part, p.Label, p.H / 2 + 3, 180)
			end
		elseif kind == "ball" then
			make(zoneModel, p.Name or "Ball", Vector3.new(p.Dia, p.Dia, p.Dia), Vector3.new(p.X, GY + p.Y, p.Z), p.Color, p.Mat, Enum.PartType.Ball)
		elseif kind == "palm" then
			vcyl(zoneModel, "PalmTrunk", 1.2, 10, p.X, GY + 5, p.Z, Color3.fromRGB(140, 105, 70), Enum.Material.Wood)
			for i = 0, 2 do
				make(zoneModel, "PalmFrond", Vector3.new(10, 0.4, 2.4), CFrame.new(p.X, GY + 10.4, p.Z) * CFrame.Angles(0, i * math.pi / 3, 0), Color3.fromRGB(60, 160, 80), Enum.Material.Grass)
			end
		elseif kind == "pine" then
			vcyl(zoneModel, "PineTrunk", 1.2, 4, p.X, GY + 2, p.Z, wood, Enum.Material.Wood)
			local tiers = { { 8, 3, 5 }, { 6, 3, 7.5 }, { 4, 3, 10 } }
			for _, t in tiers do
				make(zoneModel, "PineTier", Vector3.new(t[1], t[2], t[1]), CFrame.new(p.X, GY + t[3], p.Z) * CFrame.Angles(0, math.pi / 4, 0), Color3.fromRGB(35, 105, 70), Enum.Material.Grass)
			end
			make(zoneModel, "PineSnow", Vector3.new(2.2, 1, 2.2), Vector3.new(p.X, GY + 12, p.Z), Color3.fromRGB(250, 252, 255), Enum.Material.Snow)
		elseif kind == "bush" then
			-- change59: jhaadi (2 gol hisse). Walk-through, collide nahi karti
			local s = p.S or 1
			local col = p.Color or Color3.fromRGB(55, 125, 65)
			local main = make(zoneModel, "Bush", Vector3.new(4 * s, 3 * s, 4 * s), Vector3.new(p.X, GY + 1.3 * s, p.Z), col, Enum.Material.Grass, Enum.PartType.Ball)
			main.CanCollide = false
			local side = make(zoneModel, "BushSide", Vector3.new(2.6 * s, 2.2 * s, 2.6 * s), Vector3.new(p.X + 1.7 * s, GY + 0.9 * s, p.Z + 0.6 * s), col:Lerp(Color3.new(1, 1, 1), 0.08), Enum.Material.Grass, Enum.PartType.Ball)
			side.CanCollide = false
		elseif kind == "rock" then
			-- change59: patthar (thoda tedha). Collide karta hai
			local s = p.S or 1
			make(zoneModel, "Rock", Vector3.new(3 * s, 2 * s, 2.6 * s), CFrame.new(p.X, GY + 0.8 * s, p.Z) * CFrame.Angles(0, math.rad(p.Rot or 0), math.rad(6)), p.Color or Color3.fromRGB(125, 125, 132), Enum.Material.Slate)
		elseif kind == "flower" then
			-- change59: phool (tana + sar). Walk-through
			local s = p.S or 1
			local stem = vcyl(zoneModel, "FlowerStem", 0.25, 1.6 * s, p.X, GY + 0.8 * s, p.Z, Color3.fromRGB(60, 140, 70), Enum.Material.Grass)
			stem.CanCollide = false
			local head = make(zoneModel, "FlowerHead", Vector3.new(1.1 * s, 1.1 * s, 1.1 * s), Vector3.new(p.X, GY + 1.8 * s, p.Z), p.Color or Color3.fromRGB(255, 120, 160), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			head.CanCollide = false
		elseif kind == "lamp" then
			vcyl(zoneModel, "LampPole", 0.6, 8, p.X, GY + 4, p.Z, Color3.fromRGB(30, 32, 44), Enum.Material.Metal)
			local bulb = make(zoneModel, "LampBulb", Vector3.new(1.8, 1.8, 1.8), Vector3.new(p.X, GY + 8.6, p.Z), p.Color, Enum.Material.Neon, Enum.PartType.Ball)
			local light = Instance.new("PointLight")
			light.Color = p.Color
			light.Range = 18
			light.Brightness = 1
			light.Parent = bulb
		elseif kind == "building" then
			local body = box(zoneModel, p.Name or p.Label, p.W, p.H, p.D, p.X, p.Z, p.Color, p.Mat)
			make(zoneModel, "Roof", Vector3.new(p.W + 2, 1, p.D + 2), Vector3.new(p.X, GY + p.H + 0.5, p.Z), p.Roof, Enum.Material.Slate)
			make(zoneModel, "Door", Vector3.new(4, 6, 0.4), Vector3.new(p.X, GY + 3, p.Z - p.D / 2 - 0.2), Color3.fromRGB(80, 55, 40), Enum.Material.Wood)
			billboard(body, p.Label, p.H / 2 + 3.5, 200, Color3.fromRGB(255, 220, 120))
			if p.Panel then
				addPrompt(body, p.Action or "Open", p.Label, openPanelFor(p.Feature, p.Panel))
			end
		end
	end
end

local function buildZone(world: Instance, zone)
	local model = Instance.new("Model")
	model.Name = "Zone_" .. zone.Id
	model.Parent = world

	make(model, "Ground", Vector3.new(World.ZoneSize, 1, World.ZoneSize), Vector3.new(zone.X, GY - 0.5, zone.Z), zone.Ground, zone.Material)

	-- Entrance arch
	local zEdge = zone.Z - World.ZoneSize / 2 + 2
	box(model, "ArchPostL", 1.5, 14, 1.5, zone.X - 8, zEdge, Color3.fromRGB(95, 70, 55), Enum.Material.Wood)
	box(model, "ArchPostR", 1.5, 14, 1.5, zone.X + 8, zEdge, Color3.fromRGB(95, 70, 55), Enum.Material.Wood)
	local beam = make(model, "ArchBeam", Vector3.new(18, 2, 1.5), Vector3.new(zone.X, GY + 14.5, zEdge), Color3.fromRGB(95, 70, 55), Enum.Material.Wood)
	billboard(beam, zone.Name, 3, 240, Color3.fromRGB(255, 220, 120))

	if zone.Id == "Market" then
		buildMarket(model, zone)
	elseif zone.Id == "Park" then
		buildPark(model, zone)
	elseif zone.Id == "Workshop" then
		buildWorkshop(model, zone)
	else
		-- change11: naye zones WorldExpansion.Builders se (Pet Meadow, Forge Hill ...)
		local build = WorldExpansion.Builders[zone.Id]
		if build then
			build(model, zone, { make = make, box = box, vcyl = vcyl, billboard = billboard, addPrompt = addPrompt, openPanelFor = openPanelFor, tree = tree, stall = stall, GY = GY })
		end
	end
	buildProps(model, zone)

	for _, npc in World.Npcs do
		if npc.Zone == zone.Id then
			buildNpc(model, npc)
		end
	end
end

local function buildRoads(world: Instance)
	local roads = Instance.new("Folder")
	roads.Name = "Roads"
	roads.Parent = world
	local road = Color3.fromRGB(70, 72, 80)
	local ROAD_Y = GY + 0.0 -- top = GY + 0.15
	local function strip(name, size, x, z)
		make(roads, name, size, Vector3.new(x, ROAD_Y, z), road, Enum.Material.Asphalt)
	end
	strip("MainRoad", Vector3.new(12, 0.3, 98), 0, 79) -- Town (z 30) se cross road tak
	strip("CrossRoad", Vector3.new(270, 0.3, 10), 0, 128)
	for _, zone in World.Zones do
		if zone.Z < 250 then
			strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 14), zone.X, 135)
		end
	end
	-- change13: doosri row (Z = 330) tak sadak
	strip("LinkRoad", Vector3.new(10, 0.3, 134), 65, 195)
	strip("CrossRoad2", Vector3.new(270, 0.3, 10), 0, 262)
	-- change1: teesri row (Z = 470) tak sadak
	strip("LinkRoad2", Vector3.new(10, 0.3, 140), 65, 332)
	strip("CrossRoad3", Vector3.new(270, 0.3, 10), 0, 402)
	for _, zone in World.Zones do
		if zone.Z >= 250 and zone.Z < 400 then
			strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 16), zone.X, 272)
		elseif zone.Z >= 400 then
			strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 16), zone.X, 412)
		end
	end

	-- Signpost: Town se aate hue dikhta hai
	local post = box(roads, "SignPostPole", 0.6, 6, 0.6, 12, 112, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
	local board = make(roads, "SignBoard", Vector3.new(14, 6, 0.6), Vector3.new(12, GY + 7, 112), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = "NEW AREAS\nSunny Market  <--\nLakeside Park  v\nWorkshop Row  -->\nMore areas: follow the road south"
	label.Parent = gui
	post.Name = "SignPostPole"
end

local function buildStars(world: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Stars"
	folder.Parent = world
	for _, star in World.Stars do
		local part = make(folder, "Star_" .. star.Id, Vector3.new(2.4, 2.4, 2.4), star.Pos, Color3.fromRGB(255, 210, 50), Enum.Material.Neon, Enum.PartType.Ball)
		part.CanCollide = false
		part:SetAttribute("StarId", star.Id)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 220, 90)
		light.Range = 10
		light.Brightness = 1
		light.Parent = part
		CollectionService:AddTag(part, "WorldStar")
	end
end

-- ---------------------------------------------------------------
-- Rules
-- ---------------------------------------------------------------
local function checkZones(player: Player, w, pos: Vector3)
	local half = World.ZoneSize / 2
	for _, zone in World.Zones do
		if math.abs(pos.X - zone.X) <= half and math.abs(pos.Z - zone.Z) <= half and pos.Y < 60 then
			if not UnlockService.IsUnlocked(player, zone.Unlock) then
				local now = os.clock()
				if now - (lastWarn[player] or -10) > 4 then
					lastWarn[player] = now
					notify(player, `You can't enter {zone.Name} yet. Keep playing to unlock it!`)
				end
				local character = player.Character
				if character then
					character:PivotTo(CFrame.new(zone.X, 5, 122))
				end
				return
			elseif not w.Zones[zone.Id] then
				w.Zones[zone.Id] = true
				DataService.AddCoins(player, World.DiscoverReward, true)
				notify(player, `Discovered {zone.Name}! +{World.DiscoverReward} coins`)
				push(player)
				save(player)
			end
		end
	end
end

local function checkStars(player: Player, w, pos: Vector3)
	for _, star in World.Stars do
		if not w.Stars[star.Id] and (star.Pos - pos).Magnitude <= World.StarRadius then
			local zone = World.ZoneById[star.Zone]
			if zone and UnlockService.IsUnlocked(player, zone.Unlock) then
				w.Stars[star.Id] = true
				DataService.AddCoins(player, World.StarReward, true)
				local found = count(w.Stars)
				notify(player, `Golden Star found! +{World.StarReward} coins ({found}/{#World.Stars})`)
				if found >= #World.Stars then
					DataService.AddGems(player, World.AllStarsGems)
					notify(player, `All golden stars found! +{World.AllStarsGems} gems`)
				end
				push(player)
				save(player)
			end
		end
	end
end

local function onAction(player: Player, action, arg)
	if action ~= "Go" or type(arg) ~= "string" then
		return
	end
	local now = os.clock()
	if now - (lastGo[player] or -10) < 2 then
		return
	end
	local character = player.Character
	if not character or not rootOf(player) then
		return
	end

	local target = nil
	if arg == "Home" then
		local plot = PlotService.GetPlot(player)
		local spawn = plot and plot:FindFirstChild("PlotSpawn")
		if spawn then
			target = spawn.Position + Vector3.new(0, 4, 0)
		end
	elseif arg == "Town" then
		target = Vector3.new(0, 5, 32)
	else
		local zone = World.ZoneById[arg]
		if zone then
			if not UnlockService.IsUnlocked(player, zone.Unlock) then
				notify(player, `You can't go to {zone.Name} yet. Keep playing to unlock it!`)
				return
			end
			local rec = record(player)
			if World.FastTravelNeedsVisit and not (rec and rec.Zones[zone.Id]) then
				notify(player, `Walk to {zone.Name} once to unlock fast travel there.`)
				return
			end
			target = World.ZoneSpawn(zone)
		end
	end
	if target then
		lastGo[player] = now
		character:PivotTo(CFrame.new(target))
	end
end

function WorldService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "WorldState", "WorldRequest", "WorldAction", "WorldDialogue", "WorldOpen" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	WorldActivities.Init({
		DataService = DataService,
		UnlockService = UnlockService,
		Notify = notify,
		Save = save,
		Push = push,
		Record = record,
		Kit = { make = make, billboard = billboard, addPrompt = addPrompt, openPanelFor = openPanelFor, GY = GY },
	})

	-- Duniya banao
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace
	buildRoads(world)
	for _, zone in World.Zones do
		buildZone(world, zone)
	end
	buildStars(world)
	WorldActivities.Build(world)

	remotes.WorldAction.OnServerEvent:Connect(onAction)
	remotes.WorldRequest.OnServerEvent:Connect(function(player)
		push(player)
	end)

	DataService.OnLoaded(function(player)
		record(player)
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastGo[player] = nil
		lastWarn[player] = nil
		talkIndex[player] = nil
		WorldActivities.PlayerLeft(player)
	end)

	-- Har 0.5 sec: zone + star check
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.5)
			tick += 1
			for _, player in Players:GetPlayers() do
				local root = rootOf(player)
				local w = root and record(player)
				if w then
					local pos = root.Position
					checkStars(player, w, pos)
					WorldActivities.Tick(player, w, pos, tick)
					WorldExpansion.UpdateArea(player, pos)
					if tick % 2 == 0 then
						checkZones(player, w, pos)
					end
				end
			end
		end
	end)
end

return WorldService