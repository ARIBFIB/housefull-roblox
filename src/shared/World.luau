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
World.FastTravelNeedsVisit = true -- zone pehli baar chal ke dekho, phir Map se teleport (false = pehle se teleport)

-- Unlock = Unlocks.luau ki Id. X, Z = zone ka center.
World.Zones = {
	{ Id = "Market", Name = "Sunny Market", Unlock = "ZoneMarket", X = -130, Z = 190, Desc = "Bank, stalls and a clock tower.",
		Ground = Color3.fromRGB(205, 175, 125), Material = Enum.Material.Cobblestone },
	{ Id = "Park", Name = "Lakeside Park", Unlock = "ZonePark", X = 0, Z = 190, Desc = "A pond, trees and a fountain.",
		Ground = Color3.fromRGB(110, 170, 85), Material = Enum.Material.Grass },
	{ Id = "Workshop", Name = "Workshop Row", Unlock = "ZoneWorkshop", X = 130, Z = 190, Desc = "Facility Hall and a giant gear.",
		Ground = Color3.fromRGB(150, 150, 158), Material = Enum.Material.Concrete },
	-- change11: dusri qatar (Row = 2), "Southern Frontier" region
	{ Id = "Meadow", Name = "Pet Meadow", Unlock = "ZoneMeadow", X = -65, Z = 330, Row = 2, Desc = "Pet Shop, a fusion pen and a friendly trainer.",
		Ground = Color3.fromRGB(150, 205, 120), Material = Enum.Material.Grass },
	{ Id = "Forge", Name = "Forge Hill", Unlock = "ZoneForge", X = 65, Z = 330, Row = 2, Desc = "Gear Store, Skill Academy and a great anvil.",
		Ground = Color3.fromRGB(125, 125, 135), Material = Enum.Material.Slate },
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
	{ Id = "D1", Zone = "Meadow", Pos = Vector3.new(-108, 2, 372) },
	{ Id = "D2", Zone = "Meadow", Pos = Vector3.new(-24, 2, 372) },
	{ Id = "D3", Zone = "Meadow", Pos = Vector3.new(-24, 2, 298) },
	{ Id = "D4", Zone = "Meadow", Pos = Vector3.new(-30, 2, 335) },
	{ Id = "F1", Zone = "Forge", Pos = Vector3.new(24, 2, 372) },
	{ Id = "F2", Zone = "Forge", Pos = Vector3.new(106, 2, 292) },
	{ Id = "F3", Zone = "Forge", Pos = Vector3.new(24, 2, 292) },
	{ Id = "F4", Zone = "Forge", Pos = Vector3.new(108, 2, 355) },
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
	{
		Id = "Pip", Name = "Pip the Pet Trainer", Zone = "Meadow", X = -50, Z = 338,
		Shirt = Color3.fromRGB(255, 150, 190),
		Lines = {
			"Welcome to Pet Meadow! Every pet you have gives your coins a little boost.",
			"Got spare pets? The Fusion Pen turns 3 Common pets into 1 Uncommon one.",
			"Rarer fusions need more pets: 4 Uncommon, or 6 Rare. Each one costs a few coins.",
			"Psst... a golden star is hiding near the hay bales!",
		},
	},
	{
		Id = "Brak", Name = "Forge Master Brak", Zone = "Forge", X = 80, Z = 318,
		Shirt = Color3.fromRGB(150, 175, 255),
		Lines = {
			"Welcome to Forge Hill! Gear has three slots: Tool, Accessory and Charm.",
			"A Tool earns you more coins, an Accessory boosts house income, a Charm grows your Jar.",
			"Upgrade gear with coins and Enhancement Stones, then evolve it into a rarer tier.",
			"Up the terrace, the Skill Academy gives you a skill point every level from level 2.",
		},
	},
}

World.NpcById = {}
for _, npc in World.Npcs do
	World.NpcById[npc.Id] = npc
end

-- change13 (Module 51): Region 2 - teen naye zones (Beach Cove, Snow Peak, Neon District) Town ke SOUTH me, doosri row (Z = 330).
-- Pehli row (Market, Park, Workshop) Z = 190 par hai. Beech ki sadak Z = 262 par hai (WorldService.buildRoads banata hai).
-- Har zone ki apni shakal, NPC, 4 golden stars aur kaam ki imaratein (World.Props). Props data se bante hain: WorldService.buildProps.
local function addZone(zone)
	table.insert(World.Zones, zone)
	World.ZoneById[zone.Id] = zone
end
addZone({ Id = "Beach", Name = "Beach Cove", Unlock = "ZoneBeach", X = -130, Z = 330, Desc = "Sand, sea and a Pet Fusion Hut.",
	Ground = Color3.fromRGB(238, 218, 160), Material = Enum.Material.Sand })
addZone({ Id = "Snow", Name = "Snow Peak", Unlock = "ZoneSnow", X = 0, Z = 330, Desc = "Gear Lodge, Skill Cabin and an ice rink.",
	Ground = Color3.fromRGB(232, 238, 248), Material = Enum.Material.Snow })
addZone({ Id = "Tech", Name = "Neon District", Unlock = "ZoneTech", X = 130, Z = 330, Desc = "Mission Center, Decor Studio and Titles Hall.",
	Ground = Color3.fromRGB(48, 52, 68), Material = Enum.Material.Concrete })

-- Golden stars (zone me 4-4)
for _, star in ipairs({
	{ Id = "B1", Zone = "Beach", Pos = Vector3.new(-172, 2, 300) },
	{ Id = "B2", Zone = "Beach", Pos = Vector3.new(-92, 2, 362) },
	{ Id = "B3", Zone = "Beach", Pos = Vector3.new(-128, 2, 352) },
	{ Id = "B4", Zone = "Beach", Pos = Vector3.new(-168, 2, 366) },
	{ Id = "S1", Zone = "Snow", Pos = Vector3.new(-42, 2, 304) },
	{ Id = "S2", Zone = "Snow", Pos = Vector3.new(40, 2, 306) },
	{ Id = "S3", Zone = "Snow", Pos = Vector3.new(-34, 2, 372) },
	{ Id = "S4", Zone = "Snow", Pos = Vector3.new(0, 2, 330) },
	{ Id = "T1", Zone = "Tech", Pos = Vector3.new(94, 2, 302) },
	{ Id = "T2", Zone = "Tech", Pos = Vector3.new(168, 2, 304) },
	{ Id = "T3", Zone = "Tech", Pos = Vector3.new(98, 2, 366) },
	{ Id = "T4", Zone = "Tech", Pos = Vector3.new(162, 2, 372) },
}) do
	table.insert(World.Stars, star)
	World.StarById[star.Id] = star
end

-- NPCs: tips jo is game ke asli systems ke baare me sahi hain
for _, npc in ipairs({
	{
		Id = "Coral", Name = "Captain Coral", Zone = "Beach", X = -130, Z = 302,
		Shirt = Color3.fromRGB(60, 170, 200),
		Lines = {
			"Welcome to Beach Cove! Salt air, soft sand, happy pets.",
			"Meadow, Mystic and Cosmic eggs hold rarer pets than the Basic egg. The odds are always shown.",
			"Three Common pets can be fused into one Uncommon pet at the Pet Fusion Hut.",
			"The Lucky Wheel gives one free spin every day. Come back tomorrow!",
		},
	},
	{
		Id = "Frost", Name = "Ranger Frost", Zone = "Snow", X = 0, Z = 300,
		Shirt = Color3.fromRGB(200, 70, 70),
		Lines = {
			"Brrr! Snow Peak is cold, but the Gear Lodge is warm.",
			"You can wear one Tool, one Accessory and one Charm. Each one helps your earnings.",
			"Every player level gives a skill point from level 2: Collector, Builder or Trader.",
			"You get one free skill respec. After that it costs gems, so choose with care.",
		},
	},
	{
		Id = "Volt", Name = "Dr. Volt", Zone = "Tech", X = 130, Z = 300,
		Shirt = Color3.fromRGB(150, 90, 220),
		Lines = {
			"Welcome to the Neon District! Everything here glows, even the floor.",
			"The Mission Center has story missions and weekly missions with bonus gems.",
			"The Decor Studio lets you paint your walls and floors.",
			"Titles earned from trophies show over your head. Find all the golden stars too!",
		},
	},
}) do
	table.insert(World.Npcs, npc)
	World.NpcById[npc.Id] = npc
end

-- Props: data se bante hain (WorldService.buildProps). T = box | cyl | ball | palm | pine | lamp | building
-- Coordinates world ke asli X, Z hain. building = imarat + chhat + darwaza + naam; Panel ho to E dabane par wo screen khulti hai.
local D = Color3.fromRGB
local M = Enum.Material
World.Props = {
	Beach = {
		{ T = "box", Name = "Sea", X = -130, Z = 370, W = 98, H = 0.5, D = 18, Color = D(60, 170, 230), Mat = M.Glass, Alpha = 0.3 },
		{ T = "box", Name = "Pier", X = -130, Z = 356, W = 6, H = 0.8, D = 20, Color = D(150, 110, 75), Mat = M.WoodPlanks },
		{ T = "building", X = -160, Z = 318, W = 14, H = 8, D = 12, Color = D(255, 170, 120), Mat = M.WoodPlanks, Roof = D(220, 90, 70),
			Label = "Pet Fusion Hut", Feature = "Fusion", Panel = "Fusion", Action = "Open Fusion" },
		{ T = "building", X = -100, Z = 318, W = 10, H = 7, D = 10, Color = D(90, 200, 220), Mat = M.WoodPlanks, Roof = D(255, 220, 90),
			Label = "Lucky Wheel", Feature = "Spin", Panel = "Spin", Action = "Open Wheel" },
		{ T = "cyl", Name = "Lighthouse", X = -96, Z = 350, Dia = 6, H = 26, Color = D(245, 245, 250), Mat = M.Concrete, Label = "Lighthouse" },
		{ T = "cyl", Name = "LighthouseBand", X = -96, Z = 350, Dia = 6.3, H = 4, Y = 16, Color = D(220, 60, 60), Mat = M.Concrete },
		{ T = "ball", Name = "LighthouseLamp", X = -96, Z = 350, Dia = 4, Y = 28, Color = D(255, 240, 140), Mat = M.Neon },
		{ T = "palm", X = -172, Z = 296 }, { T = "palm", X = -150, Z = 345 }, { T = "palm", X = -108, Z = 300 },
		{ T = "palm", X = -170, Z = 350 }, { T = "palm", X = -90, Z = 322 }, { T = "palm", X = -145, Z = 296 },
		{ T = "box", Name = "UmbrellaPole", X = -122, Z = 336, W = 0.4, H = 6, D = 0.4, Color = D(240, 240, 240), Mat = M.Metal },
		{ T = "box", Name = "UmbrellaTop", X = -122, Z = 336, W = 7, H = 0.6, D = 7, Color = D(255, 90, 120), Mat = M.Fabric, Raise = 6 },
		{ T = "box", Name = "UmbrellaPole", X = -138, Z = 342, W = 0.4, H = 6, D = 0.4, Color = D(240, 240, 240), Mat = M.Metal },
		{ T = "box", Name = "UmbrellaTop", X = -138, Z = 342, W = 7, H = 0.6, D = 7, Color = D(90, 190, 255), Mat = M.Fabric, Raise = 6 },
	},
	Snow = {
		{ T = "building", X = -28, Z = 318, W = 16, H = 10, D = 12, Color = D(125, 88, 62), Mat = M.WoodPlanks, Roof = D(240, 245, 250),
			Label = "Gear Lodge", Feature = "Equipment", Panel = "Equipment", Action = "Open Gear" },
		{ T = "building", X = 28, Z = 318, W = 12, H = 8, D = 10, Color = D(110, 100, 145), Mat = M.WoodPlanks, Roof = D(240, 245, 250),
			Label = "Skill Cabin", Feature = "Skills", Panel = "Skills", Action = "Open Skills" },
		{ T = "cyl", Name = "IceRink", X = 0, Z = 348, Dia = 28, H = 0.4, Color = D(170, 225, 255), Mat = M.Ice, Label = "Ice Rink" },
		{ T = "box", Name = "PeakRock", X = 0, Z = 372, W = 26, H = 12, D = 16, Color = D(120, 125, 140), Mat = M.Slate },
		{ T = "box", Name = "PeakMid", X = 0, Z = 372, W = 17, H = 9, D = 11, Color = D(150, 155, 170), Mat = M.Slate, Raise = 12 },
		{ T = "box", Name = "PeakSnow", X = 0, Z = 372, W = 9, H = 7, D = 6, Color = D(250, 252, 255), Mat = M.Snow, Raise = 21, Label = "Snow Peak" },
		{ T = "ball", Name = "SnowmanBody", X = -36, Z = 335, Dia = 5, Y = 2.5, Color = D(250, 252, 255), Mat = M.Snow },
		{ T = "ball", Name = "SnowmanHead", X = -36, Z = 335, Dia = 3.2, Y = 6, Color = D(250, 252, 255), Mat = M.Snow },
		{ T = "ball", Name = "SnowmanBody", X = 36, Z = 345, Dia = 5, Y = 2.5, Color = D(250, 252, 255), Mat = M.Snow },
		{ T = "ball", Name = "SnowmanHead", X = 36, Z = 345, Dia = 3.2, Y = 6, Color = D(250, 252, 255), Mat = M.Snow },
		{ T = "pine", X = -44, Z = 296 }, { T = "pine", X = 44, Z = 298 }, { T = "pine", X = -46, Z = 350 },
		{ T = "pine", X = 46, Z = 360 }, { T = "pine", X = -20, Z = 300 }, { T = "pine", X = 18, Z = 296 },
		{ T = "pine", X = -40, Z = 372 }, { T = "pine", X = 40, Z = 376 },
	},
	Tech = {
		{ T = "building", X = 102, Z = 318, W = 18, H = 12, D = 12, Color = D(60, 70, 115), Mat = M.Metal, Roof = D(40, 200, 255),
			Label = "Mission Center", Feature = "Missions", Panel = "Missions", Action = "Open Missions" },
		{ T = "building", X = 156, Z = 318, W = 14, H = 10, D = 12, Color = D(150, 70, 190), Mat = M.Metal, Roof = D(255, 90, 200),
			Label = "Decor Studio", Feature = "Decor", Panel = "Decor", Action = "Open Decor" },
		{ T = "building", X = 130, Z = 346, W = 12, H = 9, D = 10, Color = D(235, 165, 60), Mat = M.Metal, Roof = D(255, 230, 120),
			Label = "Titles Hall", Feature = "Titles", Panel = "Titles", Action = "Open Titles" },
		{ T = "cyl", Name = "HologramTower", X = 130, Z = 372, Dia = 3, H = 24, Color = D(30, 32, 44), Mat = M.Metal, Label = "Hologram Tower" },
		{ T = "ball", Name = "HologramOrb", X = 130, Z = 372, Dia = 10, Y = 29, Color = D(60, 230, 255), Mat = M.Neon },
		{ T = "lamp", X = 96, Z = 296, Color = D(255, 70, 190) }, { T = "lamp", X = 164, Z = 296, Color = D(60, 230, 255) },
		{ T = "lamp", X = 96, Z = 336, Color = D(60, 230, 255) }, { T = "lamp", X = 164, Z = 336, Color = D(255, 70, 190) },
		{ T = "lamp", X = 96, Z = 372, Color = D(255, 70, 190) }, { T = "lamp", X = 164, Z = 372, Color = D(60, 230, 255) },
		{ T = "box", Name = "NeonStripA", X = 130, Z = 332, W = 70, H = 0.2, D = 1, Color = D(60, 230, 255), Mat = M.Neon },
		{ T = "box", Name = "NeonStripB", X = 130, Z = 296, W = 70, H = 0.2, D = 1, Color = D(255, 70, 190), Mat = M.Neon },
	},
}

return World