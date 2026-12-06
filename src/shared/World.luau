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