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

-- [R3] Region 3 "Far Lands" (change1): Dune Bazaar (desert market) + Crystal Cavern (underground mine), teesri row (Z = 470).
-- Saath me: daily errands, secret spots, resource nodes, region rewards (WorldActivities.luau inhe chalata hai).
addZone({ Id = "Desert", Name = "Dune Bazaar", Unlock = "ZoneDesert", X = -130, Z = 470, Desc = "Pet Market, spice crates and a sun pyramid.",
	Ground = Color3.fromRGB(222, 178, 108), Material = Enum.Material.Sandstone })
addZone({ Id = "Cave", Name = "Crystal Cavern", Unlock = "ZoneCave", X = 0, Z = 470, Desc = "Crystal Forge, gem veins and glowing rock.",
	Ground = Color3.fromRGB(46, 40, 66), Material = Enum.Material.Slate })

for _, star in ipairs({
	{ Id = "DS1", Zone = "Desert", Pos = Vector3.new(-174, 2, 432) },
	{ Id = "DS2", Zone = "Desert", Pos = Vector3.new(-86, 2, 436) },
	{ Id = "DS3", Zone = "Desert", Pos = Vector3.new(-176, 2, 514) },
	{ Id = "DS4", Zone = "Desert", Pos = Vector3.new(-130, 2, 476) },
	{ Id = "CV1", Zone = "Cave", Pos = Vector3.new(-40, 2, 436) },
	{ Id = "CV2", Zone = "Cave", Pos = Vector3.new(40, 2, 436) },
	{ Id = "CV3", Zone = "Cave", Pos = Vector3.new(-40, 2, 512) },
	{ Id = "CV4", Zone = "Cave", Pos = Vector3.new(40, 2, 512) },
}) do
	table.insert(World.Stars, star)
	World.StarById[star.Id] = star
end

for _, npc in ipairs({
	{
		Id = "Zahra", Name = "Trader Zahra", Zone = "Desert", X = -130, Z = 436,
		Shirt = Color3.fromRGB(220, 120, 60),
		Lines = {
			"Welcome to Dune Bazaar! The finest pets in the whole desert.",
			"The Pet Market is open to everyone. Pets boost your coins, so collect them!",
			"Spice crates refill after a short wait. Come back and collect again.",
			"Secrets sleep under the sand. Walk close to the sparkles to wake them.",
		},
	},
	{
		Id = "Quartz", Name = "Miner Quartz", Zone = "Cave", X = 0, Z = 436,
		Shirt = Color3.fromRGB(120, 80, 200),
		Lines = {
			"Careful, the Crystal Cavern glows. Mind your step!",
			"Crystal veins pay coins. The rare gem vein pays a gem but needs a long rest.",
			"The Crystal Forge opens your Facilities, just like Workshop Row.",
			"Visit every area and find every star in a region for a big bonus.",
		},
	},
}) do
	table.insert(World.Npcs, npc)
	World.NpcById[npc.Id] = npc
end

-- Resource nodes: ProximityPrompt se, server par cooldown. Coins "earned" hain (multiplier lagta hai), Gems seedhe.
World.NodeKinds = {
	Spice = { Name = "Spice Crate", Action = "Collect", Color = D(230, 130, 50), Mat = M.WoodPlanks, Coins = 60, Gems = 0, Cooldown = 90 },
	Crystal = { Name = "Crystal Vein", Action = "Mine", Color = D(110, 200, 255), Mat = M.Neon, Round = true, Coins = 120, Gems = 0, Cooldown = 120 },
	Gem = { Name = "Rare Gem Vein", Action = "Mine", Color = D(255, 90, 200), Mat = M.Neon, Round = true, Coins = 0, Gems = 1, Cooldown = 900 },
}
World.Nodes = {
	{ Id = "N_D1", Zone = "Desert", Kind = "Spice", X = -170, Z = 462 },
	{ Id = "N_D2", Zone = "Desert", Kind = "Spice", X = -92, Z = 468 },
	{ Id = "N_D3", Zone = "Desert", Kind = "Spice", X = -104, Z = 492 },
	{ Id = "N_C1", Zone = "Cave", Kind = "Crystal", X = -30, Z = 480 },
	{ Id = "N_C2", Zone = "Cave", Kind = "Crystal", X = 30, Z = 480 },
	{ Id = "N_C3", Zone = "Cave", Kind = "Crystal", X = -22, Z = 506 },
	{ Id = "N_C4", Zone = "Cave", Kind = "Crystal", X = 22, Z = 506 },
	{ Id = "N_G1", Zone = "Cave", Kind = "Gem", X = 0, Z = 498 },
}

-- Secret spots: chhupi jagah, paas jaane par ek baar inaam. Pos pe halki sparkle dikhti hai.
World.Secrets = {
	{ Id = "SE_Market", Zone = "Market", Name = "Cellar Door", Pos = Vector3.new(-84, 2, 232), Coins = 100 },
	{ Id = "SE_Park", Zone = "Park", Name = "Whispering Bench", Pos = Vector3.new(-46, 2, 214), Coins = 100 },
	{ Id = "SE_Workshop", Zone = "Workshop", Name = "Gear Graveyard", Pos = Vector3.new(172, 2, 190), Coins = 100 },
	{ Id = "SE_Beach", Zone = "Beach", Name = "Hidden Cove", Pos = Vector3.new(-176, 2, 330), Coins = 150 },
	{ Id = "SE_Snow", Zone = "Snow", Name = "Ice Cave Mouth", Pos = Vector3.new(46, 2, 330), Coins = 150 },
	{ Id = "SE_Tech", Zone = "Tech", Name = "Server Closet", Pos = Vector3.new(98, 2, 346), Coins = 150 },
	{ Id = "SE_Desert", Zone = "Desert", Name = "Buried Tomb", Pos = Vector3.new(-96, 2, 516), Coins = 250, Gems = 1 },
	{ Id = "SE_Cave", Zone = "Cave", Name = "Dragon Gem", Pos = Vector3.new(0, 2, 512), Coins = 250, Gems = 2 },
}
World.SecretById = {}
for _, secret in World.Secrets do
	World.SecretById[secret.Id] = secret
end

-- Daily errand: ek NPC se saaman lo, doosre NPC ko do. Dono zones khule hon to hi aaj ka kaam banta hai.
World.Errands = {
	{ Id = "E1", From = "Mina", To = "Sam", Item = "a basket of guavas", Coins = 150 },
	{ Id = "E2", From = "Sam", To = "Gus", Item = "a jar of pond water", Coins = 150 },
	{ Id = "E3", From = "Gus", To = "Mina", Item = "a shiny spare gear", Coins = 150 },
	{ Id = "E4", From = "Coral", To = "Frost", Item = "a pearl necklace", Coins = 300, Gems = 1 },
	{ Id = "E5", From = "Frost", To = "Volt", Item = "a frozen circuit board", Coins = 300, Gems = 1 },
	{ Id = "E6", From = "Volt", To = "Coral", Item = "a glowing battery", Coins = 300, Gems = 1 },
	{ Id = "E7", From = "Zahra", To = "Mina", Item = "a bag of desert spices", Coins = 500, Gems = 1 },
	{ Id = "E8", From = "Quartz", To = "Gus", Item = "a raw crystal", Coins = 500, Gems = 1 },
	{ Id = "E9", From = "Mina", To = "Zahra", Item = "a crate of fresh guavas", Coins = 500, Gems = 1 },
	{ Id = "E10", From = "Gus", To = "Quartz", Item = "a sturdy drill bit", Coins = 500, Gems = 1 },
}
World.ErrandById = {}
for _, errand in World.Errands do
	World.ErrandById[errand.Id] = errand
end

-- Region complete (har zone dekha + region ke sab stars): Tier x ye inaam, ek baar
World.RegionRewardGems = 5
World.RegionRewardCoins = 1000

World.Props.Desert = {
	{ T = "building", X = -160, Z = 448, W = 16, H = 8, D = 12, Color = D(232, 150, 90), Mat = M.Sandstone, Roof = D(170, 60, 60),
		Label = "Pet Market", Feature = "Pets", Panel = "Pets", Action = "Open Pets" },
	{ T = "building", X = -100, Z = 448, W = 12, H = 7, D = 10, Color = D(200, 160, 110), Mat = M.Fabric, Roof = D(240, 220, 160),
		Label = "Caravan Rest" },
	{ T = "box", Name = "PyramidBase", X = -130, Z = 500, W = 32, H = 8, D = 32, Color = D(214, 176, 104), Mat = M.Sandstone, Label = "Sun Pyramid" },
	{ T = "box", Name = "PyramidMid", X = -130, Z = 500, W = 24, H = 8, D = 24, Color = D(222, 186, 112), Mat = M.Sandstone, Raise = 8 },
	{ T = "box", Name = "PyramidTop", X = -130, Z = 500, W = 16, H = 8, D = 16, Color = D(230, 196, 122), Mat = M.Sandstone, Raise = 16 },
	{ T = "box", Name = "PyramidCap", X = -130, Z = 500, W = 8, H = 6, D = 8, Color = D(255, 215, 90), Mat = M.Neon, Raise = 24 },
	{ T = "cyl", Name = "OasisWater", X = -165, Z = 500, Dia = 20, H = 0.4, Color = D(70, 175, 225), Mat = M.Glass, Label = "Oasis" },
	{ T = "box", Name = "Dune", X = -100, Z = 505, W = 24, H = 2.5, D = 16, Color = D(235, 196, 128), Mat = M.Sand },
	{ T = "cyl", Name = "Cactus", X = -100, Z = 478, Dia = 1.8, H = 6, Color = D(70, 140, 75), Mat = M.Grass },
	{ T = "cyl", Name = "CactusArm", X = -98.4, Z = 478, Dia = 1.2, H = 3, Y = 4.2, Color = D(70, 140, 75), Mat = M.Grass },
	{ T = "cyl", Name = "Cactus", X = -176, Z = 480, Dia = 1.8, H = 5, Color = D(70, 140, 75), Mat = M.Grass },
	{ T = "palm", X = -176, Z = 490 }, { T = "palm", X = -154, Z = 512 }, { T = "palm", X = -174, Z = 514 },
	{ T = "palm", X = -100, Z = 490 }, { T = "palm", X = -92, Z = 462 },
	{ T = "box", Name = "StallCounter", X = -130, Z = 452, W = 9, H = 3, D = 3, Color = D(150, 110, 75), Mat = M.WoodPlanks, Label = "Spice Stall" },
	{ T = "box", Name = "StallAwning", X = -130, Z = 452, W = 10.5, H = 0.5, D = 5, Color = D(235, 90, 60), Mat = M.Fabric, Raise = 6.5 },
}

World.Props.Cave = {
	{ T = "box", Name = "CaveWallBack", X = 0, Z = 518, W = 100, H = 16, D = 4, Color = D(60, 54, 84), Mat = M.Slate },
	{ T = "box", Name = "CaveWallL", X = -48, Z = 470, W = 4, H = 16, D = 100, Color = D(60, 54, 84), Mat = M.Slate },
	{ T = "box", Name = "CaveWallR", X = 48, Z = 470, W = 4, H = 16, D = 100, Color = D(60, 54, 84), Mat = M.Slate },
	{ T = "building", X = 0, Z = 448, W = 18, H = 10, D = 12, Color = D(70, 60, 110), Mat = M.Metal, Roof = D(160, 90, 255),
		Label = "Crystal Forge", Feature = "Facilities", Panel = "Facilities", Action = "Open Facilities" },
	{ T = "box", Name = "GreatCrystal", X = 0, Z = 478, W = 5, H = 20, D = 5, Color = D(150, 110, 255), Mat = M.Neon, Label = "Great Crystal" },
	{ T = "box", Name = "Crystal", X = -30, Z = 455, W = 3, H = 12, D = 3, Color = D(80, 210, 255), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = -26, Z = 458, W = 2, H = 8, D = 2, Color = D(255, 90, 200), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = 30, Z = 455, W = 3, H = 14, D = 3, Color = D(160, 110, 255), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = 34, Z = 458, W = 2, H = 9, D = 2, Color = D(80, 210, 255), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = -38, Z = 498, W = 3, H = 16, D = 3, Color = D(160, 110, 255), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = 38, Z = 500, W = 3, H = 11, D = 3, Color = D(255, 90, 200), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = -12, Z = 514, W = 2, H = 9, D = 2, Color = D(80, 210, 255), Mat = M.Neon },
	{ T = "box", Name = "Crystal", X = 14, Z = 514, W = 3, H = 13, D = 3, Color = D(255, 90, 200), Mat = M.Neon },
	{ T = "lamp", X = -40, Z = 444, Color = D(160, 110, 255) }, { T = "lamp", X = 40, Z = 444, Color = D(80, 210, 255) },
	{ T = "lamp", X = -40, Z = 490, Color = D(80, 210, 255) }, { T = "lamp", X = 40, Z = 490, Color = D(160, 110, 255) },
	{ T = "box", Name = "Rail", X = -14, Z = 480, W = 1.2, H = 0.2, D = 60, Color = D(90, 90, 100), Mat = M.Metal },
	{ T = "box", Name = "MineCart", X = -14, Z = 466, W = 4, H = 2.5, D = 3, Color = D(150, 90, 60), Mat = M.Metal, Label = "Mine Cart" },
}

-- [R5] Bus stops (change3): sadak ke kinare, E dabao to World Map khulta hai (fast travel wahin se)
World.BusStops = {
	{ Id = "BS_Town", Name = "Town Bus Stop", X = 10, Z = 100 },
	{ Id = "BS_Row1", Name = "Outskirts Bus Stop", X = 76, Z = 120 },
	{ Id = "BS_Row2", Name = "Frontier Bus Stop", X = 76, Z = 254 },
	{ Id = "BS_Row3", Name = "Far Lands Bus Stop", X = 76, Z = 394 },
}

-- change59: nature props (bush / rock / flower). Walk-through jhaadi + phool, pond ke kinare patthar.
local function addProps(zoneId, list)
	World.Props[zoneId] = World.Props[zoneId] or {}
	for _, p in list do
		table.insert(World.Props[zoneId], p)
	end
end

local PINK, YELLOW, WHITE, RED = D(255, 120, 160), D(255, 210, 70), D(245, 245, 250), D(235, 75, 75)

addProps("Park", {
	{ T = "bush", X = -44, Z = 186 }, { T = "bush", X = 44, Z = 214, S = 1.2 }, { T = "bush", X = -22, Z = 238 }, { T = "bush", X = 28, Z = 222 },
	{ T = "rock", X = -20, Z = 176, Rot = 20 }, { T = "rock", X = 19, Z = 206, Rot = 70, S = 1.3 }, { T = "rock", X = 8, Z = 172, Rot = 140, S = 0.8 },
	{ T = "flower", X = -28, Z = 165, Color = PINK }, { T = "flower", X = -26.5, Z = 166.5, Color = YELLOW }, { T = "flower", X = -29.5, Z = 166.5, Color = WHITE },
	{ T = "flower", X = 26, Z = 168, Color = YELLOW }, { T = "flower", X = 27.5, Z = 169.5, Color = RED }, { T = "flower", X = 24.5, Z = 169.5, Color = PINK },
	{ T = "flower", X = -26, Z = 224, Color = RED }, { T = "flower", X = -24.5, Z = 225.5, Color = WHITE }, { T = "flower", X = -27.5, Z = 225.5, Color = YELLOW },
	{ T = "flower", X = 24, Z = 236, Color = PINK }, { T = "flower", X = 25.5, Z = 237.5, Color = WHITE }, { T = "flower", X = 22.5, Z = 237.5, Color = RED },
})

addProps("Market", {
	{ T = "bush", X = -90, Z = 160 }, { T = "bush", X = -170, Z = 196 }, { T = "bush", X = -170, Z = 240 }, { T = "bush", X = -90, Z = 238, S = 1.1 },
	{ T = "flower", X = -146, Z = 184, Color = RED }, { T = "flower", X = -144.5, Z = 185.5, Color = YELLOW }, { T = "flower", X = -147.5, Z = 185.5, Color = PINK },
	{ T = "flower", X = -114, Z = 196, Color = YELLOW }, { T = "flower", X = -112.5, Z = 197.5, Color = WHITE }, { T = "flower", X = -115.5, Z = 197.5, Color = RED },
})

-- change60: baaki zones ke nature + detail props. Positions pehle se bani imaratein / stars / NPC se door check ki hain.
local LAMP_WARM, LAMP_ICE = D(255, 220, 120), D(160, 210, 255)
local SCRAP, ICEROCK, METAL = D(110, 108, 112), D(150, 160, 180), D(70, 75, 95)
local SNOWBUSH, TECHBUSH = D(190, 215, 200), D(40, 110, 90)
local NEON_C, NEON_P = D(60, 230, 255), D(255, 70, 190)

addProps("Workshop", {
	{ T = "rock", X = 90, Z = 200, Rot = 30, Color = SCRAP }, { T = "rock", X = 170, Z = 215, Rot = 100, S = 1.2, Color = SCRAP },
	{ T = "rock", X = 120, Z = 150, Rot = 60, S = 0.9, Color = SCRAP }, { T = "rock", X = 142, Z = 150, Rot = 150, Color = SCRAP },
	{ T = "bush", X = 88, Z = 170 }, { T = "bush", X = 172, Z = 170 }, { T = "bush", X = 95, Z = 232 }, { T = "bush", X = 165, Z = 236, S = 1.1 },
	{ T = "lamp", X = 105, Z = 200, Color = LAMP_WARM }, { T = "lamp", X = 155, Z = 200, Color = LAMP_WARM },
})

addProps("Beach", {
	{ T = "rock", X = -165, Z = 340, Rot = 40, S = 1.2, Color = D(170, 160, 140) }, { T = "rock", X = -112, Z = 345, Rot = 110, Color = D(170, 160, 140) },
	{ T = "rock", X = -88, Z = 366, Rot = 10, S = 0.9, Color = D(170, 160, 140) },
	{ T = "bush", X = -176, Z = 312 }, { T = "bush", X = -84, Z = 300 }, { T = "bush", X = -84, Z = 340 }, { T = "bush", X = -118, Z = 298 },
	{ T = "flower", X = -150, Z = 330, Color = PINK }, { T = "flower", X = -148.5, Z = 331.5, Color = YELLOW }, { T = "flower", X = -151.5, Z = 331.5, Color = WHITE },
	{ T = "flower", X = -110, Z = 332, Color = RED }, { T = "flower", X = -108.5, Z = 333.5, Color = YELLOW }, { T = "flower", X = -111.5, Z = 333.5, Color = PINK },
	{ T = "flower", X = -134, Z = 322, Color = WHITE },
})

addProps("Snow", {
	{ T = "rock", X = -24, Z = 350, Rot = 20, Color = ICEROCK }, { T = "rock", X = 24, Z = 336, Rot = 80, S = 1.2, Color = ICEROCK },
	{ T = "rock", X = -44, Z = 330, Rot = 130, S = 0.9, Color = ICEROCK }, { T = "rock", X = 30, Z = 368, Rot = 50, Color = ICEROCK },
	{ T = "bush", X = -8, Z = 314, Color = SNOWBUSH }, { T = "bush", X = 10, Z = 314, Color = SNOWBUSH },
	{ T = "bush", X = -44, Z = 360, Color = SNOWBUSH }, { T = "bush", X = 44, Z = 356, Color = SNOWBUSH, S = 1.1 },
	{ T = "lamp", X = -14, Z = 330, Color = LAMP_ICE }, { T = "lamp", X = 14, Z = 330, Color = LAMP_ICE },
})

addProps("Tech", {
	{ T = "rock", X = 120, Z = 300, Rot = 25, Color = METAL }, { T = "rock", X = 142, Z = 304, Rot = 95, S = 0.9, Color = METAL },
	{ T = "rock", X = 86, Z = 348, Rot = 160, S = 1.1, Color = METAL },
	{ T = "bush", X = 86, Z = 320, Color = TECHBUSH }, { T = "bush", X = 174, Z = 320, Color = TECHBUSH },
	{ T = "bush", X = 110, Z = 362, Color = TECHBUSH }, { T = "bush", X = 150, Z = 362, Color = TECHBUSH },
	{ T = "flower", X = 112, Z = 336, Color = NEON_C }, { T = "flower", X = 113.5, Z = 337.5, Color = NEON_P }, { T = "flower", X = 110.5, Z = 337.5, Color = NEON_C },
	{ T = "flower", X = 148, Z = 336, Color = NEON_P }, { T = "flower", X = 149.5, Z = 337.5, Color = NEON_C }, { T = "flower", X = 146.5, Z = 337.5, Color = NEON_P },
})

return World