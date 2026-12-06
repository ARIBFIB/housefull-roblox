<#
 change28.ps1 - Housefull : Module 20 - Open world (zones, roads, NPCs, stars, landmarks, map)
 Project folder se run karo:
   .\change28.ps1

 Ye kya karta hai (koi backup nahi banta, do baar run karna safe hai):
   1. src/shared/World.luau                 - NAYA: zones, NPC dialogue, golden stars, rewards
   2. src/server/Services/WorldService.luau - NAYA: duniya banata hai (roads, 3 zones, buildings, NPCs, stars) + rules
   3. src/client/WorldUI.luau               - NAYA: "Map" panel (teleport), NPC dialogue box, stars chhupana, building se panel kholna
   4. Unlocks.luau me 3 nayi entries (ZoneMarket, ZonePark, ZoneWorkshop), UnlockUI me chhota patch (Gui optional)
   5. MenuBar item "Map", Main.server / Main.client wiring, Config 0.28.0

 Duniya (sab naye zones Town ke SOUTH me, purane coins/jobs/plots ko nahi chhuta):
   - Main Road (Town se) + Cross Road, har zone ka arch + signpost
   - Sunny Market  : Bank building (Bank panel kholta hai), Upgrade Stall, Clock Tower, NPC "Mina"
   - Lakeside Park : pond, Fountain landmark, ped, benches, NPC "Old Sam"
   - Workshop Row  : Facility Hall (Facilities panel kholta hai), Giant Gear landmark, crates, NPC "Gadget Gus"
   - 12 Golden Stars (zone me 4-4), hidden spots; har star ek baar (+30 coins), sab mil gaye to +5 gems
   - Zone pehli baar dekhne par +100 coins ("Discovered!")
   - Zones UNLOCK se khulte hain (Unlocks.luau). Locked zone me ghuso to wapas road par bhej diya jata hai.
   - Map button (Sunny Market unlock hone par dikhta hai): Home / Town / unlocked zones par teleport

 Rules: server hi sab decide karta hai (reward, teleport, unlock). Kuch kabhi cheena nahi jata.
 Testing: src/shared/Unlocks.luau me UnlockAll = true karo to sab zones khul jate hain.
#>

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

foreach ($need in 'src/server/Services/UnlockService.luau','src/shared/Unlocks.luau','src/client/UnlockUI.luau','src/client/MenuBar.luau','src/server/Services/PlotService.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Pehle change27 tak chalao, aur script Housefull folder se chalao."
        return
    }
}

function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [System.IO.File]::WriteAllText($full, $Content.TrimStart("`r","`n").Replace("`r`n","`n"), $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

function Patch-ProjectFile([string]$RelPath, [scriptblock]$Transform) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $old = [System.IO.File]::ReadAllText($full).Replace("`r`n","`n")
    $new = & $Transform $old
    if ($new -ne $old) {
        [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
        Ok "Patched: $RelPath"
    } else {
        Info "Already up to date: $RelPath"
    }
}

# ---------------------------------------------------------------
# 1. shared/World.luau
# ---------------------------------------------------------------
Info "Step 1/6: shared/World.luau"

$worldShared = @'
--!nonstrict
-- World (change28): zones, NPC dialogue, golden stars. Shared; SERVER decide karta hai, client sirf dikhata hai.
-- Zones Town ke SOUTH (positive Z) me hain. Ground ki upri sataha y = 0.2.

local World = {}

World.ZoneSize = 100
World.GroundY = 0.2

World.DiscoverReward = 100 -- coins, zone pehli baar dekhne par
World.StarReward = 30 -- coins, har golden star par
World.AllStarsGems = 5 -- sab stars milne par
World.TalkReward = 20 -- coins, NPC ki saari baatein sunne par (ek baar)
World.StarRadius = 6 -- studs

-- Unlock = Unlocks.luau ki Id. X, Z = zone ka center.
World.Zones = {
	{ Id = "Market", Name = "Sunny Market", Unlock = "ZoneMarket", X = -130, Z = 190, Desc = "Bank, stalls and a clock tower.",
		Ground = Color3.fromRGB(205, 175, 125), Material = Enum.Material.Cobblestone },
	{ Id = "Park", Name = "Lakeside Park", Unlock = "ZonePark", X = 0, Z = 190, Desc = "A pond, trees and a fountain.",
		Ground = Color3.fromRGB(110, 170, 85), Material = Enum.Material.Grass },
	{ Id = "Workshop", Name = "Workshop Row", Unlock = "ZoneWorkshop", X = 130, Z = 190, Desc = "Facility Hall and a giant gear.",
		Ground = Color3.fromRGB(150, 150, 158), Material = Enum.Material.Concrete },
}

World.ZoneById = {}
for _, zone in World.Zones do
	World.ZoneById[zone.Id] = zone
end

-- Teleport point: zone ke andar, entrance ke paas
function World.ZoneSpawn(zone): Vector3
	return Vector3.new(zone.X, 5, zone.Z - 44)
end

-- Chhupe hue Golden Stars (zone me 4-4)
World.Stars = {
	{ Id = "M1", Zone = "Market", Pos = Vector3.new(-176, 2, 236) },
	{ Id = "M2", Zone = "Market", Pos = Vector3.new(-84, 2, 146) },
	{ Id = "M3", Zone = "Market", Pos = Vector3.new(-155, 2, 147) },
	{ Id = "M4", Zone = "Market", Pos = Vector3.new(-130, 2, 199) },
	{ Id = "P1", Zone = "Park", Pos = Vector3.new(-45, 2, 238) },
	{ Id = "P2", Zone = "Park", Pos = Vector3.new(0, 2, 235) },
	{ Id = "P3", Zone = "Park", Pos = Vector3.new(46, 2, 146) },
	{ Id = "P4", Zone = "Park", Pos = Vector3.new(-30, 2, 190) },
	{ Id = "W1", Zone = "Workshop", Pos = Vector3.new(84, 2, 236) },
	{ Id = "W2", Zone = "Workshop", Pos = Vector3.new(176, 2, 236) },
	{ Id = "W3", Zone = "Workshop", Pos = Vector3.new(176, 2, 144) },
	{ Id = "W4", Zone = "Workshop", Pos = Vector3.new(130, 2, 230) },
}

World.StarById = {}
for _, star in World.Stars do
	World.StarById[star.Id] = star
end

-- NPCs: simple dialogue, har "Talk" par agli line
World.Npcs = {
	{
		Id = "Mina", Name = "Mina the Shopkeeper", Zone = "Market", X = -118, Z = 168,
		Shirt = Color3.fromRGB(230, 90, 120),
		Lines = {
			"Welcome to Sunny Market! I sell the freshest guavas in town.",
			"Tip: coins in the Bank are safe. A rebirth never takes them.",
			"Short on coins? A Bank chore pays a little, any time.",
			"Psst... golden stars are hidden all around the town.",
		},
	},
	{
		Id = "Sam", Name = "Old Sam", Zone = "Park", X = 24, Z = 190,
		Shirt = Color3.fromRGB(80, 130, 200),
		Lines = {
			"The pond is quiet today. Good for thinking.",
			"Your facilities keep working even while you are away.",
			"A Big Jar upgrade lets them store more coins.",
			"I found a golden star behind a tree once. Or was it a dream?",
		},
	},
	{
		Id = "Gus", Name = "Gadget Gus", Zone = "Workshop", X = 110, Z = 185,
		Shirt = Color3.fromRGB(240, 170, 60),
		Lines = {
			"Gears, gadgets, gizmos! Welcome to Workshop Row.",
			"The Facility Hall is right behind me. Upgrade your buildings there.",
			"Every building has special level names. Collect them all!",
			"No debt can ever take your buildings. Relax and build!",
		},
	},
}

World.NpcById = {}
for _, npc in World.Npcs do
	World.NpcById[npc.Id] = npc
end

return World
'@
Write-ProjectFile 'src/shared/World.luau' $worldShared

# ---------------------------------------------------------------
# 2. WorldService
# ---------------------------------------------------------------
Info "Step 2/6: WorldService"

$worldService = @'
--!nonstrict
-- WorldService (change28): open world banata hai aur uske rules chalata hai.
-- Data: data.World = { Zones = {[Id]=true}, Stars = {[Id]=true}, Talked = {[NpcId]=true} }
-- Zone check / star collect polling se hota hai (Touched par bharosa nahi), sab server par.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)
local UnlockService = require(script.Parent.UnlockService)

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
	for _, key in { "Zones", "Stars", "Talked" } do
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
	remotes.WorldState:FireClient(player, {
		Zones = table.clone(w.Zones),
		Stars = table.clone(w.Stars),
		TotalStars = #World.Stars,
	})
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
	end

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
		strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 14), zone.X, 135)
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
	label.Text = "NEW AREAS\nSunny Market  <--\nLakeside Park  v\nWorkshop Row  -->"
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

	-- Duniya banao
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace
	buildRoads(world)
	for _, zone in World.Zones do
		buildZone(world, zone)
	end
	buildStars(world)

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
					if tick % 2 == 0 then
						checkZones(player, w, pos)
					end
				end
			end
		end
	end)
end

return WorldService
'@
Write-ProjectFile 'src/server/Services/WorldService.luau' $worldService

# ---------------------------------------------------------------
# 3. WorldUI
# ---------------------------------------------------------------
Info "Step 3/6: WorldUI"

$worldUI = @'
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
'@
Write-ProjectFile 'src/client/WorldUI.luau' $worldUI

# ---------------------------------------------------------------
# 4. Unlocks + UnlockUI patch
# ---------------------------------------------------------------
Info "Step 4/6: Unlocks entries (zones) + UnlockUI patch"

Patch-ProjectFile 'src/shared/Unlocks.luau' {
    param($c)
    if ($c.Contains('ZoneMarket')) { return $c }
    $entries = @(
        "`t{ Id = `"ZoneMarket`", Name = `"Sunny Market`", Desc = `"A new area with a bank, stalls and a clock tower.`", Gui = `"HousefullWorld`", Minutes = 18, House = 1 },",
        "`t{ Id = `"ZonePark`", Name = `"Lakeside Park`", Desc = `"A calm park with a pond and a fountain.`", Minutes = 22, House = 2 },",
        "`t{ Id = `"ZoneWorkshop`", Name = `"Workshop Row`", Desc = `"Machines, crates and a giant gear.`", Minutes = 28, House = 3 },"
    ) -join "`n"
    $re = [regex]'(?m)^(\t\{ Id = "Pets".*\},)[ \t]*$'
    if ($re.IsMatch($c)) {
        return $re.Replace($c, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $m.Groups[1].Value + "`n" + $entries }, 1)
    }
    Warn "Unlocks.luau me Pets line nahi mili - 3 zone entries (ZoneMarket, ZonePark, ZoneWorkshop) khud List me add karo."
    return $c
}

Patch-ProjectFile 'src/client/UnlockUI.luau' {
    param($c)
    $old = 'local g = playerGui:WaitForChild(def.Gui, 10)'
    $new = 'local g = def.Gui and playerGui:WaitForChild(def.Gui, 10)'
    if ($c.Contains($new)) { return $c }
    if ($c.Contains($old)) { return $c.Replace($old, $new) }
    Warn "UnlockUI.luau me expected line nahi mili - zone entries (Gui nahi) par error aa sakta hai. 'def.Gui and' khud lagao."
    return $c
}

# ---------------------------------------------------------------
# 5. Wiring
# ---------------------------------------------------------------
Info "Step 5/6: Main + MenuBar wiring"

Patch-ProjectFile 'src/server/Main.server.luau' {
    param($c)
    if ($c.Contains('WorldService')) { return $c }
    $block = "local WorldService = require(script.Parent.Services.WorldService)`nWorldService.Init(DataService, PlotService) -- open world (change28); StabilityService se pehle`n`n"
    foreach ($marker in @('local StabilityService = require(', 'print(`[{Config.GameName}] Server started')) {
        if ($c.Contains($marker)) { return $c.Replace($marker, $block + $marker) }
    }
    Warn "Main.server.luau me marker nahi mila - WorldService.Init(DataService, PlotService) khud add karo (StabilityService se pehle)."
    return $c
}

Patch-ProjectFile 'src/client/Main.client.luau' {
    param($c)
    if ($c.Contains('WorldUI')) { return $c }
    $block = "-- World (change28): UnlockUI se PEHLE (Map button ko unlock hide kare)`nlocal WorldUI = require(script.Parent.WorldUI)`nWorldUI.Init()`n`n"
    foreach ($marker in @('-- Unlocks (change27)', '-- Unified menu bar (change18)')) {
        if ($c.Contains($marker)) { return $c.Replace($marker, $block + $marker) }
    }
    Warn "Main.client.luau me marker nahi mila - WorldUI.Init() UnlockUI.Init() se PEHLE khud add karo."
    return $c
}

Patch-ProjectFile 'src/client/MenuBar.luau' {
    param($c)
    if ($c.Contains('HousefullWorld')) { return $c }
    $item = '{ gui = "HousefullWorld", panel = "WorldPanel" },'
    foreach ($anchor in @('HousefullFacilities', 'HousefullBank', 'HousefullSettings')) {
        $re = [regex]('(?m)^(\s*)\{ gui = "' + $anchor + '"')
        if ($re.IsMatch($c)) {
            return $re.Replace($c, ('${1}' + $item + "`n" + '${1}{ gui = "' + $anchor + '"'), 1)
        }
    }
    Warn 'MenuBar.luau ITEMS me jagah nahi mili - { gui = "HousefullWorld", panel = "WorldPanel" }, khud add karo.'
    return $c
}

# ---------------------------------------------------------------
# 6. Version
# ---------------------------------------------------------------
Info "Step 6/6: version 0.28.0"
Patch-ProjectFile 'src/shared/Config.luau' {
    param($c)
    return $c.Replace('Version = "0.27.0"', 'Version = "0.28.0"')
}

Write-Host ""
Ok "change28 applied (v0.28.0)."
Write-Host "Test: Unlocks.luau me UnlockAll = true karo -> Play -> Main Road se south ki taraf chalo (z ~130 par Cross Road)."
Write-Host "3 zones: Sunny Market (left), Lakeside Park (beech), Workshop Row (right). Pehli baar dekhne par '+100 coins' toast."
Write-Host "Mina/Old Sam/Gadget Gus par E dabao = dialogue. Bank building / Facility Hall / Upgrade Stall par E = panel khulta hai."
Write-Host "Golden stars (12) chhupe hain: paas jao = +30 coins, phir wo gayab. Map button se teleport."
Write-Host "Stop + Play: stars/zones wapas 'found' rehne chahiye. Testing ke baad UnlockAll = false kar do."
Write-Host "Agle step (change29: audio system) ke liye 'next' likho."