--!nonstrict
-- House levels and Rebirth rules. Shared so the UI can show them; the SERVER enforces everything.
-- Tune the numbers here. Level 1 is free, every next level costs more and pays more.

local Progression = {}

Progression.Levels = {
	{ Name = "Starter Cottage", Cost = 0, MaxFurniture = 20, JarHours = 1, IncomeMult = 1.0, RoofColor = Color3.fromRGB(150, 60, 50), RoofMaterial = Enum.Material.Slate },
	{ Name = "Cozy Home", Cost = 500, MaxFurniture = 30, JarHours = 2, IncomeMult = 1.2, RoofColor = Color3.fromRGB(70, 100, 150), RoofMaterial = Enum.Material.Slate },
	{ Name = "Family House", Cost = 2000, MaxFurniture = 40, JarHours = 3, IncomeMult = 1.5, RoofColor = Color3.fromRGB(60, 130, 80), RoofMaterial = Enum.Material.Slate },
	{ Name = "Big House", Cost = 8000, MaxFurniture = 50, JarHours = 4, IncomeMult = 1.9, RoofColor = Color3.fromRGB(120, 80, 160), RoofMaterial = Enum.Material.Slate },
	{ Name = "Mansion", Cost = 30000, MaxFurniture = 60, JarHours = 6, IncomeMult = 2.5, RoofColor = Color3.fromRGB(220, 175, 60), RoofMaterial = Enum.Material.Metal },
}

Progression.Rebirth = {
	BaseCost = 50000, -- coins for the first rebirth
	CostGrowth = 1.5, -- every rebirth costs this much more than the last
	BonusPerRebirth = 0.25, -- permanent coin bonus added to the multiplier
	GemsPerRebirth = 25, -- free gems as a reward
}

Progression.Neighborhoods = { "Sunny Street", "Maple Heights", "Lakeview", "Hilltop", "Golden Bay", "Skyline" }

function Progression.ClampLevel(level: number?): number
	return math.clamp(level or 1, 1, #Progression.Levels)
end

function Progression.LevelDef(level: number?)
	return Progression.Levels[Progression.ClampLevel(level)]
end

function Progression.MaxFurniture(level: number?): number
	return Progression.LevelDef(level).MaxFurniture
end

function Progression.RebirthBonus(rebirths: number?): number
	return (rebirths or 0) * Progression.Rebirth.BonusPerRebirth
end

function Progression.RebirthCost(rebirths: number?): number
	return math.floor(Progression.Rebirth.BaseCost * Progression.Rebirth.CostGrowth ^ (rebirths or 0))
end

function Progression.NeighborhoodName(rebirths: number?): string
	return Progression.Neighborhoods[((rebirths or 0) % #Progression.Neighborhoods) + 1]
end

return Progression
