--!nonstrict
-- Furniture catalog. Each item is built from simple parts.
-- Offset.Y is the height of the part's CENTER above the floor. Front of an item is +Z.

local Wood = Enum.Material.Wood
local Fabric = Enum.Material.Fabric
local Plastic = Enum.Material.SmoothPlastic

local function legs(x, z, height, thickness, color)
	local list = {}
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			table.insert(list, {
				Size = Vector3.new(thickness, height, thickness),
				Offset = Vector3.new(sx * x, height / 2, sz * z),
				Color = color,
				Material = Wood,
			})
		end
	end
	return list
end

local tableParts = {
	{ Size = Vector3.new(6, 0.5, 4), Offset = Vector3.new(0, 3.25, 0), Color = Color3.fromRGB(150, 105, 70), Material = Wood },
}
for _, leg in legs(2.6, 1.6, 3, 0.5, Color3.fromRGB(120, 85, 55)) do
	table.insert(tableParts, leg)
end

local Furniture = {}

Furniture.Order = { "Chair", "Table", "Bed", "Sofa", "Bookshelf", "Lamp", "TVStand", "Plant",
	"Desk", "Wardrobe", "Fridge", "FishTank", "CrystalLamp", "RoyalArmchair", "GoldenPiano",
	"Bench", "FlowerBed", "Birdbath", "Snowman", "WinterTree" }

Furniture.Items = {
	Chair = {
		Name = "Chair",
		Price = 25,
		Footprint = Vector2.new(2, 2),
		Parts = {
			{ Size = Vector3.new(1.6, 1.2, 1.6), Offset = Vector3.new(0, 0.6, 0), Color = Color3.fromRGB(139, 94, 60), Material = Wood },
			{ Size = Vector3.new(2, 0.4, 2), Offset = Vector3.new(0, 1.4, 0), Color = Color3.fromRGB(180, 60, 60), Material = Fabric },
			{ Size = Vector3.new(2, 2, 0.4), Offset = Vector3.new(0, 2.6, -0.8), Color = Color3.fromRGB(180, 60, 60), Material = Fabric },
		},
	},
	Table = {
		Name = "Table",
		Price = 60,
		Footprint = Vector2.new(6, 4),
		Parts = tableParts,
	},
	Bed = {
		Name = "Bed",
		Price = 120,
		Footprint = Vector2.new(5, 7),
		Parts = {
			{ Size = Vector3.new(5, 1, 7), Offset = Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(139, 94, 60), Material = Wood },
			{ Size = Vector3.new(4.6, 0.8, 6.2), Offset = Vector3.new(0, 1.4, 0.1), Color = Color3.fromRGB(240, 240, 240), Material = Fabric },
			{ Size = Vector3.new(3, 0.5, 1.4), Offset = Vector3.new(0, 2, -2.4), Color = Color3.fromRGB(110, 150, 220), Material = Fabric },
			{ Size = Vector3.new(5, 3, 0.5), Offset = Vector3.new(0, 1.5, -3.25), Color = Color3.fromRGB(120, 85, 55), Material = Wood },
		},
	},
	Sofa = {
		Name = "Sofa",
		Price = 150,
		Footprint = Vector2.new(7, 3),
		Parts = {
			{ Size = Vector3.new(7, 1.5, 3), Offset = Vector3.new(0, 0.75, 0), Color = Color3.fromRGB(70, 90, 140), Material = Fabric },
			{ Size = Vector3.new(7, 2, 0.8), Offset = Vector3.new(0, 2.5, -1.1), Color = Color3.fromRGB(60, 80, 130), Material = Fabric },
			{ Size = Vector3.new(0.8, 2.2, 3), Offset = Vector3.new(-3.1, 1.1, 0), Color = Color3.fromRGB(60, 80, 130), Material = Fabric },
			{ Size = Vector3.new(0.8, 2.2, 3), Offset = Vector3.new(3.1, 1.1, 0), Color = Color3.fromRGB(60, 80, 130), Material = Fabric },
		},
	},
	Bookshelf = {
		Name = "Bookshelf",
		Price = 80,
		Footprint = Vector2.new(4, 1.2),
		Parts = {
			{ Size = Vector3.new(4, 6, 1.2), Offset = Vector3.new(0, 3, 0), Color = Color3.fromRGB(110, 75, 50), Material = Wood },
			{ Size = Vector3.new(3.6, 0.7, 0.6), Offset = Vector3.new(0, 1.5, 0.45), Color = Color3.fromRGB(200, 70, 70), Material = Plastic },
			{ Size = Vector3.new(3.6, 0.7, 0.6), Offset = Vector3.new(0, 3.2, 0.45), Color = Color3.fromRGB(70, 130, 200), Material = Plastic },
			{ Size = Vector3.new(3.6, 0.7, 0.6), Offset = Vector3.new(0, 4.9, 0.45), Color = Color3.fromRGB(230, 190, 60), Material = Plastic },
		},
	},
	Lamp = {
		Name = "Lamp",
		Price = 40,
		Footprint = Vector2.new(1.4, 1.4),
		Parts = {
			{ Size = Vector3.new(1.2, 0.3, 1.2), Offset = Vector3.new(0, 0.15, 0), Color = Color3.fromRGB(40, 40, 45), Material = Plastic },
			{ Size = Vector3.new(0.3, 4, 0.3), Offset = Vector3.new(0, 2.3, 0), Color = Color3.fromRGB(60, 60, 65), Material = Plastic },
			{ Size = Vector3.new(1.6, 1.1, 1.6), Offset = Vector3.new(0, 4.85, 0), Color = Color3.fromRGB(255, 235, 190), Material = Enum.Material.Neon, Light = true },
		},
	},
	TVStand = {
		Name = "TV + Stand",
		Price = 200,
		Footprint = Vector2.new(5, 1.6),
		Parts = {
			{ Size = Vector3.new(5, 1.5, 1.6), Offset = Vector3.new(0, 0.75, 0), Color = Color3.fromRGB(50, 50, 55), Material = Wood },
			{ Size = Vector3.new(4.4, 2.6, 0.25), Offset = Vector3.new(0, 2.95, 0), Color = Color3.fromRGB(15, 15, 18), Material = Plastic },
		},
	},
	Plant = {
		Name = "Plant",
		Price = 30,
		Footprint = Vector2.new(1.4, 1.4),
		Parts = {
			{ Size = Vector3.new(1.2, 1, 1.2), Offset = Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(190, 100, 70), Material = Plastic },
			{ Size = Vector3.new(1.8, 1.8, 1.8), Offset = Vector3.new(0, 1.9, 0), Color = Color3.fromRGB(70, 140, 70), Material = Enum.Material.Grass, Ball = true },
		},
	},
}

-- change29: naye items. GemPrice = premium (gems se kharido, bech nahi sakte). Baaqi coins se.
Furniture.SellFraction = 0.5 -- bechne par price ka itna hissa wapas milta hai (sirf coin items)

Furniture.Items.Desk = {
	Name = "Desk",
	Price = 110,
	Footprint = Vector2.new(5, 2.5),
	Parts = {
		{ Size = Vector3.new(5, 0.4, 2.5), Offset = Vector3.new(0, 2.7, 0), Color = Color3.fromRGB(150, 105, 70), Material = Wood },
		{ Size = Vector3.new(0.4, 2.5, 0.4), Offset = Vector3.new(-2.2, 1.25, -1), Color = Color3.fromRGB(120, 85, 55), Material = Wood },
		{ Size = Vector3.new(0.4, 2.5, 0.4), Offset = Vector3.new(2.2, 1.25, -1), Color = Color3.fromRGB(120, 85, 55), Material = Wood },
		{ Size = Vector3.new(0.4, 2.5, 0.4), Offset = Vector3.new(-2.2, 1.25, 1), Color = Color3.fromRGB(120, 85, 55), Material = Wood },
		{ Size = Vector3.new(0.4, 2.5, 0.4), Offset = Vector3.new(2.2, 1.25, 1), Color = Color3.fromRGB(120, 85, 55), Material = Wood },
		{ Size = Vector3.new(0.4, 0.7, 0.4), Offset = Vector3.new(0, 3.25, -0.6), Color = Color3.fromRGB(40, 40, 45), Material = Plastic },
		{ Size = Vector3.new(2, 1.3, 0.15), Offset = Vector3.new(0, 4.2, -0.6), Color = Color3.fromRGB(20, 20, 24), Material = Plastic },
	},
}

Furniture.Items.Wardrobe = {
	Name = "Wardrobe",
	Price = 180,
	Footprint = Vector2.new(4, 2),
	Parts = {
		{ Size = Vector3.new(4, 7, 2), Offset = Vector3.new(0, 3.5, 0), Color = Color3.fromRGB(150, 110, 80), Material = Wood },
		{ Size = Vector3.new(1.85, 6.4, 0.15), Offset = Vector3.new(-1, 3.5, 1.05), Color = Color3.fromRGB(175, 130, 95), Material = Wood },
		{ Size = Vector3.new(1.85, 6.4, 0.15), Offset = Vector3.new(1, 3.5, 1.05), Color = Color3.fromRGB(175, 130, 95), Material = Wood },
		{ Size = Vector3.new(0.15, 0.9, 0.2), Offset = Vector3.new(-0.2, 3.5, 1.2), Color = Color3.fromRGB(230, 200, 90), Material = Enum.Material.Metal },
		{ Size = Vector3.new(0.15, 0.9, 0.2), Offset = Vector3.new(0.2, 3.5, 1.2), Color = Color3.fromRGB(230, 200, 90), Material = Enum.Material.Metal },
	},
}

Furniture.Items.Fridge = {
	Name = "Fridge",
	Price = 250,
	Footprint = Vector2.new(2.4, 2.4),
	Parts = {
		{ Size = Vector3.new(2.4, 6.4, 2.4), Offset = Vector3.new(0, 3.2, 0), Color = Color3.fromRGB(235, 238, 242), Material = Plastic },
		{ Size = Vector3.new(2.3, 0.12, 0.1), Offset = Vector3.new(0, 4.6, 1.2), Color = Color3.fromRGB(90, 95, 105), Material = Plastic },
		{ Size = Vector3.new(0.15, 1.2, 0.2), Offset = Vector3.new(0.8, 5.4, 1.25), Color = Color3.fromRGB(150, 155, 165), Material = Enum.Material.Metal },
		{ Size = Vector3.new(0.15, 1.6, 0.2), Offset = Vector3.new(0.8, 3.2, 1.25), Color = Color3.fromRGB(150, 155, 165), Material = Enum.Material.Metal },
	},
}

Furniture.Items.FishTank = {
	Name = "Fish Tank",
	Price = 400,
	Footprint = Vector2.new(3, 1.6),
	Parts = {
		{ Size = Vector3.new(3, 1.6, 1.6), Offset = Vector3.new(0, 0.8, 0), Color = Color3.fromRGB(70, 50, 38), Material = Wood },
		{ Size = Vector3.new(2.8, 0.3, 1.4), Offset = Vector3.new(0, 1.75, 0), Color = Color3.fromRGB(225, 205, 150), Material = Plastic },
		{ Size = Vector3.new(2.8, 1.6, 1.4), Offset = Vector3.new(0, 2.7, 0), Color = Color3.fromRGB(90, 175, 225), Material = Plastic },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(0.5, 2.8, 0.1), Color = Color3.fromRGB(255, 150, 50), Material = Enum.Material.Neon, Ball = true },
		{ Size = Vector3.new(3, 0.2, 1.6), Offset = Vector3.new(0, 3.6, 0), Color = Color3.fromRGB(40, 40, 45), Material = Plastic },
	},
}

-- Premium (gems)
Furniture.Items.CrystalLamp = {
	Name = "Crystal Lamp",
	Price = 0,
	GemPrice = 15,
	NoSell = true,
	Footprint = Vector2.new(1.4, 1.4),
	Parts = {
		{ Size = Vector3.new(1.2, 0.3, 1.2), Offset = Vector3.new(0, 0.15, 0), Color = Color3.fromRGB(40, 40, 55), Material = Plastic },
		{ Size = Vector3.new(0.3, 3, 0.3), Offset = Vector3.new(0, 1.8, 0), Color = Color3.fromRGB(70, 75, 95), Material = Plastic },
		{ Size = Vector3.new(1.6, 1.6, 1.6), Offset = Vector3.new(0, 4.3, 0), Color = Color3.fromRGB(120, 220, 255), Material = Enum.Material.Neon, Ball = true, Light = true },
	},
}

Furniture.Items.RoyalArmchair = {
	Name = "Royal Armchair",
	Price = 0,
	GemPrice = 30,
	NoSell = true,
	Footprint = Vector2.new(3.2, 3),
	Parts = {
		{ Size = Vector3.new(3.2, 1.4, 3), Offset = Vector3.new(0, 0.7, 0), Color = Color3.fromRGB(150, 30, 60), Material = Fabric },
		{ Size = Vector3.new(3.2, 4.4, 0.8), Offset = Vector3.new(0, 2.2, -1.1), Color = Color3.fromRGB(135, 25, 55), Material = Fabric },
		{ Size = Vector3.new(0.7, 1.8, 3), Offset = Vector3.new(-1.25, 1.5, 0), Color = Color3.fromRGB(135, 25, 55), Material = Fabric },
		{ Size = Vector3.new(0.7, 1.8, 3), Offset = Vector3.new(1.25, 1.5, 0), Color = Color3.fromRGB(135, 25, 55), Material = Fabric },
		{ Size = Vector3.new(3.2, 0.3, 0.9), Offset = Vector3.new(0, 4.55, -1.1), Color = Color3.fromRGB(240, 190, 60), Material = Enum.Material.Metal },
	},
}

Furniture.Items.GoldenPiano = {
	Name = "Golden Piano",
	Price = 0,
	GemPrice = 80,
	NoSell = true,
	Footprint = Vector2.new(5, 4),
	Parts = {
		{ Size = Vector3.new(0.5, 2, 0.5), Offset = Vector3.new(-2.2, 1, -1.6), Color = Color3.fromRGB(240, 190, 60), Material = Enum.Material.Metal },
		{ Size = Vector3.new(0.5, 2, 0.5), Offset = Vector3.new(2.2, 1, -1.6), Color = Color3.fromRGB(240, 190, 60), Material = Enum.Material.Metal },
		{ Size = Vector3.new(0.5, 2, 0.5), Offset = Vector3.new(0, 1, 1.6), Color = Color3.fromRGB(240, 190, 60), Material = Enum.Material.Metal },
		{ Size = Vector3.new(5, 1.2, 4), Offset = Vector3.new(0, 2.6, 0), Color = Color3.fromRGB(20, 20, 24), Material = Plastic },
		{ Size = Vector3.new(4.2, 0.2, 1), Offset = Vector3.new(0, 3.3, 1.4), Color = Color3.fromRGB(245, 245, 245), Material = Plastic },
		{ Size = Vector3.new(5, 2.4, 0.4), Offset = Vector3.new(0, 4.0, -1.8), Color = Color3.fromRGB(20, 20, 24), Material = Plastic },
		{ Size = Vector3.new(5.1, 0.2, 0.5), Offset = Vector3.new(0, 5.3, -1.8), Color = Color3.fromRGB(240, 190, 60), Material = Enum.Material.Metal },
	},
}

-- change32: garden items (coins) + winter event items (Event = "Winter": sirf event me bikte hain, khareede hue hamesha rakhe ja sakte hain)
Furniture.Items.Bench = {
	Name = "Garden Bench",
	Price = 70,
	Footprint = Vector2.new(4, 1.6),
	Parts = {
		{ Size = Vector3.new(0.3, 1.3, 1.4), Offset = Vector3.new(-1.7, 0.65, 0), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal },
		{ Size = Vector3.new(0.3, 1.3, 1.4), Offset = Vector3.new(1.7, 0.65, 0), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal },
		{ Size = Vector3.new(4, 0.3, 1.6), Offset = Vector3.new(0, 1.45, 0), Color = Color3.fromRGB(160, 115, 75), Material = Wood },
		{ Size = Vector3.new(4, 1.4, 0.25), Offset = Vector3.new(0, 2.3, -0.65), Color = Color3.fromRGB(150, 105, 68), Material = Wood },
	},
}

Furniture.Items.FlowerBed = {
	Name = "Flower Bed",
	Price = 120,
	Footprint = Vector2.new(4, 2),
	Parts = {
		{ Size = Vector3.new(4, 0.8, 2), Offset = Vector3.new(0, 0.4, 0), Color = Color3.fromRGB(130, 90, 60), Material = Wood },
		{ Size = Vector3.new(3.6, 0.2, 1.6), Offset = Vector3.new(0, 0.85, 0), Color = Color3.fromRGB(70, 50, 35), Material = Plastic },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(-1.4, 1.3, 0), Color = Color3.fromRGB(230, 70, 80), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(-0.7, 1.4, 0.3), Color = Color3.fromRGB(255, 160, 200), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(0, 1.3, -0.3), Color = Color3.fromRGB(250, 220, 70), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(0.7, 1.4, 0.3), Color = Color3.fromRGB(200, 120, 255), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(1.4, 1.3, 0), Color = Color3.fromRGB(255, 140, 60), Material = Plastic, Ball = true },
	},
}

Furniture.Items.Birdbath = {
	Name = "Birdbath",
	Price = 220,
	Footprint = Vector2.new(2, 2),
	Parts = {
		{ Size = Vector3.new(1.2, 0.4, 1.2), Offset = Vector3.new(0, 0.2, 0), Color = Color3.fromRGB(150, 150, 158), Material = Enum.Material.Slate },
		{ Size = Vector3.new(0.7, 1.8, 0.7), Offset = Vector3.new(0, 1.3, 0), Color = Color3.fromRGB(165, 165, 172), Material = Enum.Material.Slate },
		{ Size = Vector3.new(2, 0.5, 2), Offset = Vector3.new(0, 2.45, 0), Color = Color3.fromRGB(150, 150, 158), Material = Enum.Material.Slate },
		{ Size = Vector3.new(1.7, 0.12, 1.7), Offset = Vector3.new(0, 2.75, 0), Color = Color3.fromRGB(120, 190, 235), Material = Plastic },
	},
}

Furniture.Items.Snowman = {
	Name = "Snowman",
	Price = 600,
	Event = "Winter",
	Footprint = Vector2.new(2, 2),
	Parts = {
		{ Size = Vector3.new(2, 2, 2), Offset = Vector3.new(0, 1, 0), Color = Color3.fromRGB(245, 248, 255), Material = Plastic, Ball = true },
		{ Size = Vector3.new(1.4, 1.4, 1.4), Offset = Vector3.new(0, 2.6, 0), Color = Color3.fromRGB(245, 248, 255), Material = Plastic, Ball = true },
		{ Size = Vector3.new(1, 1, 1), Offset = Vector3.new(0, 3.8, 0), Color = Color3.fromRGB(245, 248, 255), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.15, 0.15, 0.5), Offset = Vector3.new(0, 3.8, 0.6), Color = Color3.fromRGB(255, 140, 40), Material = Plastic },
		{ Size = Vector3.new(0.15, 0.15, 0.1), Offset = Vector3.new(-0.2, 4.05, 0.45), Color = Color3.fromRGB(20, 20, 24), Material = Plastic },
		{ Size = Vector3.new(0.15, 0.15, 0.1), Offset = Vector3.new(0.2, 4.05, 0.45), Color = Color3.fromRGB(20, 20, 24), Material = Plastic },
		{ Size = Vector3.new(1.1, 0.15, 1.1), Offset = Vector3.new(0, 4.35, 0), Color = Color3.fromRGB(30, 30, 36), Material = Plastic },
		{ Size = Vector3.new(0.7, 0.6, 0.7), Offset = Vector3.new(0, 4.7, 0), Color = Color3.fromRGB(30, 30, 36), Material = Plastic },
	},
}

Furniture.Items.WinterTree = {
	Name = "Winter Tree",
	Price = 0,
	GemPrice = 25,
	NoSell = true,
	Event = "Winter",
	Footprint = Vector2.new(3, 3),
	Parts = {
		{ Size = Vector3.new(0.6, 1.2, 0.6), Offset = Vector3.new(0, 0.6, 0), Color = Color3.fromRGB(100, 70, 45), Material = Wood },
		{ Size = Vector3.new(3, 1.2, 3), Offset = Vector3.new(0, 1.8, 0), Color = Color3.fromRGB(40, 120, 70), Material = Enum.Material.Grass },
		{ Size = Vector3.new(2.2, 1.2, 2.2), Offset = Vector3.new(0, 3, 0), Color = Color3.fromRGB(45, 130, 75), Material = Enum.Material.Grass },
		{ Size = Vector3.new(1.4, 1.2, 1.4), Offset = Vector3.new(0, 4.2, 0), Color = Color3.fromRGB(50, 140, 80), Material = Enum.Material.Grass },
		{ Size = Vector3.new(0.5, 0.5, 0.5), Offset = Vector3.new(1.1, 1.9, 1.1), Color = Color3.fromRGB(230, 60, 70), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.5, 0.5, 0.5), Offset = Vector3.new(-1, 3.1, 0.8), Color = Color3.fromRGB(250, 220, 70), Material = Plastic, Ball = true },
		{ Size = Vector3.new(0.7, 0.7, 0.7), Offset = Vector3.new(0, 5.1, 0), Color = Color3.fromRGB(255, 225, 120), Material = Enum.Material.Neon, Ball = true, Light = true },
	},
}

return Furniture