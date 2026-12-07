--!nonstrict
-- Decor (change32): ghar ki deewar aur farsh ke rang. Shared; SERVER kharidne aur lagane ka kaam karta hai.
-- Index 1 muft hai (default). Kharidne ke baad hamesha apka (rebirth par bhi rehta hai, sirf sajawat hai).

local Decor = {}

Decor.Walls = {
	{ Name = "Cream", Color = Color3.fromRGB(235, 225, 205), Cost = 0 },
	{ Name = "Sky Blue", Color = Color3.fromRGB(170, 205, 235), Cost = 150 },
	{ Name = "Mint", Color = Color3.fromRGB(180, 225, 200), Cost = 150 },
	{ Name = "Blush", Color = Color3.fromRGB(240, 200, 210), Cost = 200 },
	{ Name = "Lavender", Color = Color3.fromRGB(205, 190, 235), Cost = 250 },
	{ Name = "Sunny", Color = Color3.fromRGB(250, 225, 140), Cost = 300 },
	{ Name = "Charcoal", Color = Color3.fromRGB(80, 85, 95), Cost = 400 },
}

Decor.Floors = {
	{ Name = "Oak", Color = Color3.fromRGB(160, 120, 80), Material = Enum.Material.WoodPlanks, Cost = 0 },
	{ Name = "Walnut", Color = Color3.fromRGB(95, 65, 45), Material = Enum.Material.WoodPlanks, Cost = 200 },
	{ Name = "Birch", Color = Color3.fromRGB(215, 190, 150), Material = Enum.Material.WoodPlanks, Cost = 200 },
	{ Name = "Grey Tile", Color = Color3.fromRGB(150, 155, 165), Material = Enum.Material.Slate, Cost = 300 },
	{ Name = "Carpet", Color = Color3.fromRGB(190, 120, 130), Material = Enum.Material.Fabric, Cost = 350 },
	{ Name = "Marble", Color = Color3.fromRGB(235, 235, 240), Material = Enum.Material.Marble, Cost = 600 },
}

return Decor