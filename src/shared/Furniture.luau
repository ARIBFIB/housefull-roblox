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

Furniture.Order = { "Chair", "Table", "Bed", "Sofa", "Bookshelf", "Lamp", "TVStand", "Plant" }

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

return Furniture