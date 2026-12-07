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

-- change11 (Module 49): Content Pack 1. Naye furniture items (coins + gems). Income.luau me inka income hai.
do
	local M = Enum.Material
	local function C(r, g, b) return Color3.fromRGB(r, g, b) end
	local function P(sx, sy, sz, x, y, z, color, mat, ball, light)
		return { Size = Vector3.new(sx, sy, sz), Offset = Vector3.new(x, y, z), Color = color, Material = mat or Plastic, Ball = ball, Light = light }
	end
	local function add(id, name, price, gems, fx, fz, parts)
		Furniture.Items[id] = {
			Name = name,
			Price = if gems then 0 else price,
			GemPrice = gems,
			NoSell = if gems then true else nil,
			Footprint = Vector2.new(fx, fz),
			Parts = parts,
		}
		table.insert(Furniture.Order, id)
	end

	-- ===== Living room =====
	add("Armchair", "Armchair", 90, nil, 2.6, 2.6, {
		P(2.6, 1, 2.6, 0, 0.5, 0, C(90, 110, 160), Fabric),
		P(2.6, 2.4, 0.6, 0, 1.9, -1, C(80, 100, 150), Fabric),
		P(0.5, 1.4, 2.6, -1.05, 1.3, 0, C(80, 100, 150), Fabric),
		P(0.5, 1.4, 2.6, 1.05, 1.3, 0, C(80, 100, 150), Fabric),
	})
	add("CoffeeTable", "Coffee Table", 70, nil, 3.6, 2.2, {
		P(3.6, 0.3, 2.2, 0, 1.4, 0, C(120, 85, 55), Wood),
		P(0.3, 1.3, 0.3, -1.5, 0.65, -0.8, C(90, 65, 40), Wood),
		P(0.3, 1.3, 0.3, 1.5, 0.65, -0.8, C(90, 65, 40), Wood),
		P(0.3, 1.3, 0.3, -1.5, 0.65, 0.8, C(90, 65, 40), Wood),
		P(0.3, 1.3, 0.3, 1.5, 0.65, 0.8, C(90, 65, 40), Wood),
	})
	add("Rug", "Cozy Rug", 45, nil, 6, 4, {
		P(6, 0.15, 4, 0, 0.08, 0, C(170, 70, 80), Fabric),
		P(4.6, 0.18, 2.6, 0, 0.1, 0, C(235, 200, 120), Fabric),
	})
	add("FloorLamp", "Floor Lamp", 55, nil, 1.2, 1.2, {
		P(1, 0.2, 1, 0, 0.1, 0, C(50, 50, 60), Plastic),
		P(0.2, 4.6, 0.2, 0, 2.4, 0, C(60, 60, 70), M.Metal),
		P(1.4, 1.2, 1.4, 0, 5, 0, C(255, 240, 200), M.Neon, false, true),
	})
	add("SideTable", "Side Table", 35, nil, 1.8, 1.8, {
		P(1.8, 0.25, 1.8, 0, 2, 0, C(150, 105, 70), Wood),
		P(0.3, 2, 0.3, 0, 1, 0, C(110, 78, 50), Wood),
	})
	add("Ottoman", "Ottoman", 50, nil, 2.2, 2.2, {
		P(2.2, 1.2, 2.2, 0, 0.6, 0, C(200, 120, 70), Fabric),
	})
	add("BeanBag", "Bean Bag", 65, nil, 2.6, 2.6, {
		P(2.6, 2, 2.6, 0, 1, 0, C(120, 80, 190), Fabric, true),
	})
	add("Bookcase", "Tall Bookcase", 160, nil, 4, 1.4, {
		P(4, 6.4, 1.2, 0, 3.2, 0, C(110, 76, 48), Wood),
		P(3.6, 0.3, 1.3, 0, 1.6, 0.05, C(200, 80, 80), Plastic),
		P(3.6, 0.3, 1.3, 0, 3.2, 0.05, C(80, 140, 200), Plastic),
		P(3.6, 0.3, 1.3, 0, 4.8, 0.05, C(230, 200, 90), Plastic),
	})
	add("Fireplace", "Fireplace", 500, nil, 5, 2, {
		P(5, 4.4, 1.8, 0, 2.2, 0, C(150, 80, 60), M.Brick),
		P(3, 2, 0.4, 0, 1.2, 0.8, C(30, 25, 25), Plastic),
		P(1.6, 1.2, 0.3, 0, 1, 0.9, C(255, 140, 50), M.Neon, false, true),
		P(5.4, 0.4, 2.2, 0, 4.6, 0, C(110, 76, 48), Wood),
	})
	add("Piano", "Piano", 900, nil, 5, 2.6, {
		P(5, 3.2, 2.2, 0, 1.6, 0, C(25, 25, 30), Plastic),
		P(4.6, 0.3, 1, 0, 3.3, 0.9, C(245, 245, 245), Plastic),
		P(1.6, 1.4, 1.4, 0, 0.7, 1.5, C(40, 40, 46), Plastic),
	})
	add("Mirror", "Standing Mirror", 85, nil, 2.4, 0.8, {
		P(2.2, 4.6, 0.3, 0, 2.5, 0, C(140, 100, 60), Wood),
		P(1.8, 4.2, 0.2, 0, 2.5, 0.15, C(180, 220, 240), M.Glass),
	})
	-- ===== Bedroom =====
	add("Nightstand", "Nightstand", 45, nil, 1.8, 1.6, {
		P(1.8, 1.8, 1.6, 0, 0.9, 0, C(140, 100, 65), Wood),
		P(1.2, 0.2, 0.1, 0, 1.2, 0.85, C(220, 200, 120), M.Metal),
	})
	add("Dresser", "Dresser", 140, nil, 4, 1.8, {
		P(4, 2.8, 1.8, 0, 1.4, 0, C(150, 110, 75), Wood),
		P(3.4, 0.15, 0.1, 0, 0.8, 0.95, C(230, 210, 140), M.Metal),
		P(3.4, 0.15, 0.1, 0, 1.6, 0.95, C(230, 210, 140), M.Metal),
		P(3.4, 0.15, 0.1, 0, 2.3, 0.95, C(230, 210, 140), M.Metal),
	})
	add("BunkBed", "Bunk Bed", 380, nil, 4.2, 7, {
		P(4.2, 0.8, 7, 0, 0.8, 0, C(139, 94, 60), Wood),
		P(4.2, 0.8, 7, 0, 4.4, 0, C(139, 94, 60), Wood),
		P(0.5, 6, 0.5, -1.9, 3, -3.2, C(110, 76, 48), Wood),
		P(0.5, 6, 0.5, 1.9, 3, -3.2, C(110, 76, 48), Wood),
		P(0.5, 6, 0.5, -1.9, 3, 3.2, C(110, 76, 48), Wood),
		P(0.5, 6, 0.5, 1.9, 3, 3.2, C(110, 76, 48), Wood),
		P(3.8, 0.7, 6.4, 0, 1.4, 0, C(90, 150, 220), Fabric),
		P(3.8, 0.7, 6.4, 0, 5, 0, C(230, 120, 140), Fabric),
	})
	-- ===== Kitchen =====
	add("Stove", "Stove", 300, nil, 3, 2.6, {
		P(3, 3, 2.6, 0, 1.5, 0, C(210, 210, 215), M.Metal),
		P(0.8, 0.15, 0.8, -0.7, 3.05, -0.4, C(30, 30, 34), Plastic),
		P(0.8, 0.15, 0.8, 0.7, 3.05, -0.4, C(30, 30, 34), Plastic),
		P(0.8, 0.15, 0.8, -0.7, 3.05, 0.6, C(30, 30, 34), Plastic),
		P(0.8, 0.15, 0.8, 0.7, 3.05, 0.6, C(30, 30, 34), Plastic),
	})
	add("DiningTable", "Dining Table", 260, nil, 7, 4, {
		P(7, 0.5, 4, 0, 3.2, 0, C(135, 95, 60), Wood),
		P(0.6, 3, 0.6, -3, 1.5, -1.5, C(100, 70, 45), Wood),
		P(0.6, 3, 0.6, 3, 1.5, -1.5, C(100, 70, 45), Wood),
		P(0.6, 3, 0.6, -3, 1.5, 1.5, C(100, 70, 45), Wood),
		P(0.6, 3, 0.6, 3, 1.5, 1.5, C(100, 70, 45), Wood),
	})
	add("KitchenIsland", "Kitchen Island", 420, nil, 6, 3, {
		P(6, 3.2, 3, 0, 1.6, 0, C(240, 240, 240), M.Marble),
		P(6.4, 0.3, 3.4, 0, 3.35, 0, C(60, 60, 70), M.Granite),
	})
	add("CoffeeMachine", "Coffee Machine", 180, nil, 1.6, 1.6, {
		P(1.6, 2.2, 1.6, 0, 1.1, 0, C(60, 60, 68), Plastic),
		P(1, 0.5, 0.2, 0, 1.5, 0.8, C(255, 150, 60), M.Neon),
	})
	add("WashingMachine", "Washing Machine", 350, nil, 2.8, 2.8, {
		P(2.8, 3.2, 2.8, 0, 1.6, 0, C(235, 238, 245), Plastic),
		P(1.6, 1.6, 0.2, 0, 1.7, 1.4, C(120, 190, 230), M.Glass, true),
	})
	-- ===== Study and tech =====
	add("ComputerDesk", "Computer Desk", 320, nil, 5, 2.6, {
		P(5, 0.4, 2.6, 0, 2.8, 0, C(60, 60, 70), Plastic),
		P(0.4, 2.8, 2.4, -2.3, 1.4, 0, C(60, 60, 70), Plastic),
		P(0.4, 2.8, 2.4, 2.3, 1.4, 0, C(60, 60, 70), Plastic),
		P(2, 1.4, 0.2, 0, 3.7, -0.6, C(20, 30, 40), Plastic),
		P(1.8, 1.2, 0.1, 0, 3.7, -0.5, C(90, 200, 255), M.Neon),
	})
	add("GamingPC", "Gaming Setup", 800, nil, 5.6, 2.8, {
		P(5.6, 0.4, 2.8, 0, 2.8, 0, C(25, 25, 30), Plastic),
		P(2.6, 1.5, 0.2, -1, 3.8, -0.7, C(15, 15, 20), Plastic),
		P(2.4, 1.3, 0.1, -1, 3.8, -0.6, C(170, 80, 255), M.Neon),
		P(1, 2.2, 1.4, 2.1, 4, -0.4, C(30, 30, 38), Plastic),
		P(0.2, 2, 1.2, 2.55, 4, -0.4, C(60, 255, 150), M.Neon, false, true),
	})
	add("Telescope", "Telescope", 700, nil, 2.4, 2.4, {
		P(0.3, 3.4, 0.3, -0.5, 1.7, 0, C(80, 80, 90), M.Metal),
		P(0.3, 3.4, 0.3, 0.5, 1.7, 0.4, C(80, 80, 90), M.Metal),
		P(0.3, 3.4, 0.3, 0, 1.7, -0.5, C(80, 80, 90), M.Metal),
		P(0.9, 0.9, 3.6, 0, 4, 0, C(235, 235, 240), Plastic),
	})
	add("Arcade", "Arcade Machine", 1400, nil, 2.8, 2.6, {
		P(2.8, 5.8, 2.4, 0, 2.9, 0, C(200, 40, 70), Plastic),
		P(2.2, 1.6, 0.2, 0, 4, 1.2, C(40, 220, 255), M.Neon, false, true),
		P(2.6, 0.5, 1.2, 0, 2.2, 1.3, C(30, 30, 40), Plastic),
		P(0.4, 0.4, 0.4, -0.6, 2.6, 1.4, C(255, 230, 60), Plastic, true),
		P(0.4, 0.4, 0.4, 0.6, 2.6, 1.4, C(80, 255, 120), Plastic, true),
	})
	-- ===== Garden and outdoors =====
	add("Mailbox", "Mailbox", 40, nil, 1.2, 1.2, {
		P(0.3, 2.6, 0.3, 0, 1.3, 0, C(110, 76, 48), Wood),
		P(1.2, 1, 1.6, 0, 2.9, 0, C(60, 110, 200), M.Metal),
		P(0.2, 0.6, 0.1, 0.7, 3.2, 0, C(240, 60, 60), Plastic),
	})
	add("Gnome", "Garden Gnome", 60, nil, 1.4, 1.4, {
		P(1, 1.2, 1, 0, 0.6, 0, C(60, 110, 200), Plastic),
		P(0.9, 0.9, 0.9, 0, 1.6, 0, C(240, 200, 170), Plastic, true),
		P(0.9, 1.2, 0.9, 0, 2.5, 0, C(220, 50, 50), Plastic),
		P(0.8, 0.6, 0.3, 0, 1.3, 0.4, C(250, 250, 250), Plastic),
	})
	add("Tree", "Oak Tree", 200, nil, 4, 4, {
		P(0.9, 3.4, 0.9, 0, 1.7, 0, C(100, 70, 45), Wood),
		P(4, 3.4, 4, 0, 4.6, 0, C(50, 140, 70), M.Grass, true),
	})
	add("Hedge", "Garden Hedge", 120, nil, 5, 1.6, {
		P(5, 2, 1.6, 0, 1, 0, C(40, 120, 60), M.Grass),
		P(4.4, 0.6, 1.4, 0, 2.2, 0, C(45, 130, 65), M.Grass),
	})
	add("Grill", "BBQ Grill", 380, nil, 2.8, 2, {
		P(2.4, 1.2, 1.6, 0, 2.2, 0, C(30, 30, 34), M.Metal),
		P(0.3, 1.6, 0.3, -1, 0.8, 0.6, C(50, 50, 56), M.Metal),
		P(0.3, 1.6, 0.3, 1, 0.8, 0.6, C(50, 50, 56), M.Metal),
		P(0.3, 1.6, 0.3, 0, 0.8, -0.6, C(50, 50, 56), M.Metal),
		P(1.8, 0.2, 1.2, 0, 2.85, 0, C(255, 120, 40), M.Neon),
	})
	add("Hammock", "Hammock", 300, nil, 6, 2.4, {
		P(0.4, 4, 0.4, -2.8, 2, 0, C(110, 76, 48), Wood),
		P(0.4, 4, 0.4, 2.8, 2, 0, C(110, 76, 48), Wood),
		P(5, 0.4, 1.6, 0, 2.2, 0, C(90, 190, 200), Fabric),
	})
	add("Swing", "Garden Swing", 550, nil, 5, 3, {
		P(0.4, 5, 0.4, -2.3, 2.5, 0, C(110, 76, 48), Wood),
		P(0.4, 5, 0.4, 2.3, 2.5, 0, C(110, 76, 48), Wood),
		P(5, 0.4, 0.4, 0, 5, 0, C(110, 76, 48), Wood),
		P(0.1, 3, 0.1, -0.6, 3.4, 0, C(200, 200, 200), Plastic),
		P(0.1, 3, 0.1, 0.6, 3.4, 0, C(200, 200, 200), Plastic),
		P(1.6, 0.3, 0.8, 0, 1.9, 0, C(230, 90, 90), Wood),
	})
	add("Trampoline", "Trampoline", 450, nil, 5, 5, {
		P(5, 0.4, 5, 0, 1.6, 0, C(30, 30, 40), Plastic, true),
		P(4.4, 0.2, 4.4, 0, 1.8, 0, C(60, 140, 255), Fabric, true),
		P(0.3, 1.5, 0.3, -2, 0.75, -2, C(60, 60, 70), M.Metal),
		P(0.3, 1.5, 0.3, 2, 0.75, -2, C(60, 60, 70), M.Metal),
		P(0.3, 1.5, 0.3, -2, 0.75, 2, C(60, 60, 70), M.Metal),
		P(0.3, 1.5, 0.3, 2, 0.75, 2, C(60, 60, 70), M.Metal),
	})
	add("Fountain", "Garden Fountain", 650, nil, 5, 5, {
		P(5, 1, 5, 0, 0.5, 0, C(180, 180, 190), M.Concrete, true),
		P(4.2, 0.3, 4.2, 0, 1.05, 0, C(90, 170, 240), M.Glass, true),
		P(0.9, 3, 0.9, 0, 2, 0, C(190, 190, 200), M.Concrete),
		P(2, 0.5, 2, 0, 3.6, 0, C(190, 190, 200), M.Concrete, true),
	})

	-- ===== Premium (gems, cannot be sold) =====
	add("NeonSign", "Neon Sign", nil, 20, 3.6, 0.6, {
		P(3.6, 1.8, 0.2, 0, 3, 0, C(20, 20, 28), Plastic),
		P(3, 0.3, 0.2, 0, 3.4, 0.15, C(255, 60, 160), M.Neon, false, true),
		P(3, 0.3, 0.2, 0, 2.6, 0.15, C(60, 220, 255), M.Neon, false, true),
		P(0.3, 3, 0.4, 0, 1.5, 0, C(40, 40, 50), M.Metal),
	})
	add("Chandelier", "Crystal Chandelier", nil, 45, 4, 4, {
		P(0.3, 1.5, 0.3, 0, 7, 0, C(200, 170, 60), M.Metal),
		P(3.6, 0.4, 3.6, 0, 6, 0, C(230, 190, 70), M.Metal, true),
		P(0.7, 1.2, 0.7, -1.4, 5.2, 0, C(170, 230, 255), M.Glass, false, true),
		P(0.7, 1.2, 0.7, 1.4, 5.2, 0, C(170, 230, 255), M.Glass, false, true),
		P(0.7, 1.2, 0.7, 0, 5.2, 1.4, C(170, 230, 255), M.Glass, false, true),
		P(0.7, 1.2, 0.7, 0, 5.2, -1.4, C(170, 230, 255), M.Glass, false, true),
	})
	add("Throne", "Golden Throne", nil, 60, 3.6, 3.2, {
		P(3.6, 1.6, 3.2, 0, 0.8, 0, C(235, 190, 60), M.Metal),
		P(3.6, 6, 0.8, 0, 3.6, -1.2, C(225, 180, 55), M.Metal),
		P(0.8, 2.2, 3.2, -1.4, 2.4, 0, C(225, 180, 55), M.Metal),
		P(0.8, 2.2, 3.2, 1.4, 2.4, 0, C(225, 180, 55), M.Metal),
		P(2.4, 0.4, 2, 0, 1.8, 0.2, C(170, 20, 50), Fabric),
		P(0.9, 0.9, 0.9, 0, 6.9, -1.2, C(255, 80, 120), M.Neon, true, true),
	})
	add("GiantAquarium", "Giant Aquarium", nil, 70, 7, 2.4, {
		P(7, 1.4, 2.4, 0, 0.7, 0, C(40, 40, 50), Plastic),
		P(6.6, 3.6, 2, 0, 3.2, 0, C(90, 200, 255), M.Glass),
		P(0.7, 0.4, 0.3, -1.6, 3.4, 0, C(255, 140, 50), Plastic, true),
		P(0.7, 0.4, 0.3, 1.2, 2.6, 0.2, C(255, 220, 70), Plastic, true),
		P(0.6, 0.35, 0.3, 2.2, 3.8, -0.2, C(255, 90, 140), Plastic, true),
		P(6.8, 0.3, 2.2, 0, 5.1, 0, C(40, 40, 50), Plastic),
	})
	add("HotTub", "Hot Tub", nil, 90, 5.6, 5.6, {
		P(5.6, 2, 5.6, 0, 1, 0, C(150, 90, 55), Wood, true),
		P(4.8, 0.3, 4.8, 0, 2.05, 0, C(90, 220, 255), M.Glass, true),
		P(0.9, 0.9, 0.9, -1, 2.5, 0.5, C(255, 255, 255), M.Neon, true),
		P(0.7, 0.7, 0.7, 1.2, 2.6, -0.4, C(255, 255, 255), M.Neon, true),
	})
	add("SpaceBed", "Rocket Bed", nil, 110, 4.4, 8, {
		P(4, 1.2, 7.4, 0, 0.6, 0, C(235, 60, 70), Plastic),
		P(3.6, 0.8, 5, 0, 1.6, -0.4, C(235, 235, 245), Fabric),
		P(3.4, 2.2, 2.4, 0, 1.4, 3.4, C(245, 245, 250), Plastic),
		P(1.2, 1.2, 1.2, 0, 1.7, 4.6, C(235, 60, 70), Plastic, true),
		P(1, 1, 0.4, 0, 1.6, 3.2, C(90, 200, 255), M.Neon, false, true),
		P(1.6, 0.8, 1.6, -2, 0.4, -3, C(255, 150, 40), M.Neon),
		P(1.6, 0.8, 1.6, 2, 0.4, -3, C(255, 150, 40), M.Neon),
	})
	add("Aquapark", "Mini Waterslide", nil, 130, 5, 7, {
		P(5, 0.6, 7, 0, 0.3, 0, C(80, 200, 255), M.Glass),
		P(1.2, 6, 1.2, 0, 3, -2.8, C(240, 240, 245), Plastic),
		P(2, 0.3, 6, 0, 3.4, -0.6, C(255, 110, 60), Plastic),
		P(0.4, 0.6, 6, -1, 3.8, -0.6, C(255, 150, 80), Plastic),
		P(0.4, 0.6, 6, 1, 3.8, -0.6, C(255, 150, 80), Plastic),
	})
end
return Furniture