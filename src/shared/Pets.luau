--!nonstrict
-- Pets: companions that follow you and add a coin bonus. Shared so the UI can show everything,
-- including the egg odds (always published). The SERVER does the real rolling.
-- Bonus is ADDED to the coin multiplier (x1 + passes + boost + pet), never multiplied.

local Pets = {}

Pets.MaxOwned = 40

Pets.Rarities = {
	Common = { Color = Color3.fromRGB(190, 195, 205), Size = 1.5 },
	Uncommon = { Color = Color3.fromRGB(110, 220, 130), Size = 1.7 },
	Rare = { Color = Color3.fromRGB(90, 160, 255), Size = 1.9 },
	Legendary = { Color = Color3.fromRGB(255, 190, 50), Size = 2.2 },
}

Pets.Defs = {
	kitty = { Name = "Kitty", Rarity = "Common", Bonus = 0.04, Color = Color3.fromRGB(255, 200, 150) },
	bunny = { Name = "Bunny", Rarity = "Common", Bonus = 0.04, Color = Color3.fromRGB(245, 245, 250) },
	puppy = { Name = "Puppy", Rarity = "Uncommon", Bonus = 0.08, Color = Color3.fromRGB(190, 140, 90) },
	fox = { Name = "Fox", Rarity = "Uncommon", Bonus = 0.08, Color = Color3.fromRGB(240, 130, 50) },
	panda = { Name = "Panda", Rarity = "Rare", Bonus = 0.15, Color = Color3.fromRGB(235, 235, 235) },
	dragon = { Name = "Dragon", Rarity = "Rare", Bonus = 0.25, Color = Color3.fromRGB(120, 210, 110) },
	phoenix = { Name = "Phoenix", Rarity = "Legendary", Bonus = 0.5, Color = Color3.fromRGB(255, 110, 60) },
}

-- Weights are published as percentages in the UI (weights add up to 100 here, but any total works).
Pets.Eggs = {
	Basic = {
		Name = "Basic Egg",
		Currency = "Coins",
		Price = 300,
		Odds = {
			{ Id = "kitty", Weight = 35 },
			{ Id = "bunny", Weight = 35 },
			{ Id = "puppy", Weight = 12.5 },
			{ Id = "fox", Weight = 12.5 },
			{ Id = "panda", Weight = 3 },
			{ Id = "dragon", Weight = 2 },
		},
	},
	Golden = {
		Name = "Golden Egg",
		Currency = "Gems",
		Price = 10,
		Odds = {
			{ Id = "puppy", Weight = 20 },
			{ Id = "fox", Weight = 20 },
			{ Id = "panda", Weight = 30 },
			{ Id = "dragon", Weight = 25 },
			{ Id = "phoenix", Weight = 5 },
		},
	},
}

Pets.EggOrder = { "Basic", "Golden" }

function Pets.TotalWeight(egg): number
	local total = 0
	for _, entry in egg.Odds do
		total += entry.Weight
	end
	return total
end

function Pets.Percent(egg, entry): number
	return math.floor(entry.Weight / Pets.TotalWeight(egg) * 1000 + 0.5) / 10
end

-- change35: Pet Fusion. Same-rarity pets -> 1 random pet of the next rarity. Server kaam karta hai; UI me sab publish hai.
-- Common 3 -> Uncommon, Uncommon 4 -> Rare, Rare 6 -> Legendary. Fee coins me (coin sink).
Pets.Fusion = {
	Order = { "Common", "Uncommon", "Rare" },
	Rules = {
		Common = { Count = 3, Fee = 200, Next = "Uncommon" },
		Uncommon = { Count = 4, Fee = 1000, Next = "Rare" },
		Rare = { Count = 6, Fee = 10000, Next = "Legendary" },
	},
}

-- Is rarity ke fusion se jo pets mil sakte hain (barabar chance), sorted ids
function Pets.FusionTargets(rarity: string)
	local rule = Pets.Fusion.Rules[rarity]
	local list = {}
	if rule then
		for id, def in Pets.Defs do
			if def.Rarity == rule.Next then
				table.insert(list, id)
			end
		end
		table.sort(list)
	end
	return list
end

return Pets