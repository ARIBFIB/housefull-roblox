--!nonstrict
-- Pets: companions that follow you and add a coin bonus. Shared so the UI can show everything,
-- including the egg odds (always published). The SERVER does the real rolling.
-- Bonus is ADDED to the coin multiplier (x1 + passes + boost + pet), never multiplied.

local Pets = {}

Pets.MaxOwned = 60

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

-- change11 (Module 49): Content Pack 1 - naye pets + 3 naye eggs (odds UI me publish hoti hain). Fusion targets Defs se khud banti hain.
Pets.Defs.duckling = { Name = "Duckling", Rarity = "Common", Bonus = 0.05, Color = Color3.fromRGB(255, 225, 90) }
Pets.Defs.hamster = { Name = "Hamster", Rarity = "Common", Bonus = 0.05, Color = Color3.fromRGB(225, 180, 130) }
Pets.Defs.turtle = { Name = "Turtle", Rarity = "Common", Bonus = 0.06, Color = Color3.fromRGB(110, 180, 110) }
Pets.Defs.owl = { Name = "Owl", Rarity = "Uncommon", Bonus = 0.09, Color = Color3.fromRGB(150, 115, 85) }
Pets.Defs.penguin = { Name = "Penguin", Rarity = "Uncommon", Bonus = 0.10, Color = Color3.fromRGB(45, 55, 75) }
Pets.Defs.raccoon = { Name = "Raccoon", Rarity = "Uncommon", Bonus = 0.09, Color = Color3.fromRGB(140, 140, 150) }
Pets.Defs.wolf = { Name = "Wolf", Rarity = "Rare", Bonus = 0.20, Color = Color3.fromRGB(150, 165, 185) }
Pets.Defs.tiger = { Name = "Tiger", Rarity = "Rare", Bonus = 0.22, Color = Color3.fromRGB(240, 150, 50) }
Pets.Defs.unicorn = { Name = "Unicorn", Rarity = "Rare", Bonus = 0.30, Color = Color3.fromRGB(250, 190, 235) }
Pets.Defs.griffin = { Name = "Griffin", Rarity = "Legendary", Bonus = 0.60, Color = Color3.fromRGB(215, 170, 90) }
Pets.Defs.kitsune = { Name = "Kitsune", Rarity = "Legendary", Bonus = 0.75, Color = Color3.fromRGB(255, 120, 90) }
Pets.Defs.galaxycat = { Name = "Galaxy Cat", Rarity = "Legendary", Bonus = 0.90, Color = Color3.fromRGB(130, 90, 230) }

Pets.Eggs.Meadow = {
	Name = "Meadow Egg",
	Currency = "Coins",
	Price = 1500,
	Odds = {
		{ Id = "duckling", Weight = 25 },
		{ Id = "hamster", Weight = 25 },
		{ Id = "turtle", Weight = 20 },
		{ Id = "owl", Weight = 10 },
		{ Id = "penguin", Weight = 8 },
		{ Id = "raccoon", Weight = 7 },
		{ Id = "wolf", Weight = 3 },
		{ Id = "tiger", Weight = 2 },
	},
}
Pets.Eggs.Mystic = {
	Name = "Mystic Egg",
	Currency = "Gems",
	Price = 25,
	Odds = {
		{ Id = "wolf", Weight = 22 },
		{ Id = "tiger", Weight = 22 },
		{ Id = "unicorn", Weight = 26 },
		{ Id = "panda", Weight = 10 },
		{ Id = "dragon", Weight = 10 },
		{ Id = "griffin", Weight = 6 },
		{ Id = "kitsune", Weight = 4 },
	},
}
Pets.Eggs.Cosmic = {
	Name = "Cosmic Egg",
	Currency = "Gems",
	Price = 60,
	Odds = {
		{ Id = "unicorn", Weight = 30 },
		{ Id = "dragon", Weight = 25 },
		{ Id = "griffin", Weight = 20 },
		{ Id = "phoenix", Weight = 12 },
		{ Id = "kitsune", Weight = 10 },
		{ Id = "galaxycat", Weight = 3 },
	},
}
Pets.EggOrder = { "Basic", "Golden", "Meadow", "Mystic", "Cosmic" }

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