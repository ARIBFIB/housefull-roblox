--!nonstrict
-- Facilities (change26): production buildings. Shared table; SERVER asli kaam karta hai.
-- Level 0 = banayi nahi. Level 1 = build. Har level ka apna naam hai (Level 1/2/3 nahi).
-- Rate = coins per second (multiplier collect par lagta hai). Hours = storage kitne ghante ka.

local Facilities = {}

Facilities.MaxLevel = 5

Facilities.List = {
	{
		Id = "Bakery",
		Name = "Bakery",
		Desc = "Fresh bread, sweet coins.",
		UnlockHouse = 1,
		Levels = {
			{ Name = "Oven Corner", Cost = 300, Rate = 0.5, Hours = 1 },
			{ Name = "Cozy Bakery", Cost = 600, Rate = 1.1, Hours = 2 },
			{ Name = "Village Bakehouse", Cost = 1500, Rate = 2.6, Hours = 3 },
			{ Name = "Sweet Factory", Cost = 4000, Rate = 6, Hours = 4 },
			{ Name = "Golden Patisserie", Cost = 10000, Rate = 13, Hours = 6 },
		},
	},
	{
		Id = "Workshop",
		Name = "Workshop",
		Desc = "Gadgets that pay you back.",
		UnlockHouse = 2,
		Levels = {
			{ Name = "Tinker Bench", Cost = 1200, Rate = 2, Hours = 1 },
			{ Name = "Maker Shed", Cost = 2500, Rate = 4.5, Hours = 2 },
			{ Name = "Gear Workshop", Cost = 6000, Rate = 10, Hours = 3 },
			{ Name = "Smart Workshop", Cost = 15000, Rate = 24, Hours = 4 },
			{ Name = "Inventor's Lab", Cost = 36000, Rate = 55, Hours = 6 },
		},
	},
	{
		Id = "Garden",
		Name = "Garden",
		Desc = "Plants that grow coins.",
		UnlockHouse = 3,
		Levels = {
			{ Name = "Seed Patch", Cost = 5000, Rate = 8, Hours = 1 },
			{ Name = "Herb Garden", Cost = 10000, Rate = 18, Hours = 2 },
			{ Name = "Greenhouse", Cost = 24000, Rate = 42, Hours = 3 },
			{ Name = "Orchard Grove", Cost = 60000, Rate = 100, Hours = 4 },
			{ Name = "Royal Gardens", Cost = 140000, Rate = 230, Hours = 6 },
		},
	},
}

Facilities.ById = {}
for _, def in Facilities.List do
	Facilities.ById[def.Id] = def
end

-- Storage: coins jitne is level ke Hours (+ Big Jar upgrade ke 0.5h per level) me bante hain
function Facilities.Cap(id: string, level: number, jarLevel: number): number
	local def = Facilities.ById[id]
	local lv = def and def.Levels[level]
	if not lv then
		return 0
	end
	return lv.Rate * (lv.Hours + 0.5 * jarLevel) * 3600
end

return Facilities