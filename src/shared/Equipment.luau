--!nonstrict
-- Equipment (change2 / Module 38): gear catalog, rarity, stats. Shared; SERVER decides who owns / equips what.
-- 3 slots: Tool (coin earnings), Accessory (house income), Charm (Income Jar size). Stats are ADDED, never multiplied together.
-- change3: item levels (upgrade with coins + Enhancement Stones), evolution into the next rarity, stones from level rewards / shop.
-- Tune numbers here: stats, prices, level drops, sell values.

local Equipment = {}

Equipment.Slots = { "Tool", "Accessory", "Charm" }
Equipment.SlotNote = { Tool = "Boosts coins you earn", Accessory = "Boosts house income", Charm = "Makes the Income Jar bigger" }
Equipment.MaxLevel = 10
Equipment.StatOrder = { "CoinMult", "IncomeMult", "JarSize" }
Equipment.StatNames = { CoinMult = "Coin earnings", IncomeMult = "House income", JarSize = "Income Jar size" }

-- Rarity order = weak to strong. Sell = coins when sold (shop items sell for 40% of the price instead).
Equipment.Rarities = {
	{ Id = "Common", Color = Color3.fromRGB(190, 195, 205), Sell = 40 },
	{ Id = "Uncommon", Color = Color3.fromRGB(110, 210, 120), Sell = 150 },
	{ Id = "Rare", Color = Color3.fromRGB(90, 160, 255), Sell = 600 },
	{ Id = "Epic", Color = Color3.fromRGB(190, 110, 255), Sell = 2000 },
	{ Id = "Legendary", Color = Color3.fromRGB(255, 170, 40), Sell = 8000 },
	{ Id = "Mythic", Color = Color3.fromRGB(255, 90, 120), Sell = 30000 },
	{ Id = "Unique", Color = Color3.fromRGB(80, 235, 235), Sell = 100000 },
}
Equipment.RarityById = {}
Equipment.RarityIndex = {}
for i, r in Equipment.Rarities do
	Equipment.RarityById[r.Id] = r
	Equipment.RarityIndex[r.Id] = i
end

-- Drop = the player level whose reward gives this item. Price + ReqLevel = can be bought with coins in the Gear shop.
Equipment.Items = {
	{ Id = "RustyBasket", Name = "Rusty Basket", Slot = "Tool", Rarity = "Common", Drop = 2, Desc = "An old basket. Better than bare hands.", Stats = { CoinMult = 0.05 } },
	{ Id = "CollectorNet", Name = "Collector Net", Slot = "Tool", Rarity = "Uncommon", Price = 1500, ReqLevel = 5, Desc = "A wide net that catches more coins.", Stats = { CoinMult = 0.10 } },
	{ Id = "GoldenScoop", Name = "Golden Scoop", Slot = "Tool", Rarity = "Rare", Drop = 15, Desc = "Scoops coins by the handful.", Stats = { CoinMult = 0.20 } },
	{ Id = "StarHarvester", Name = "Star Harvester", Slot = "Tool", Rarity = "Epic", Drop = 30, Desc = "Pulls coins out of thin air.", Stats = { CoinMult = 0.35 } },

	{ Id = "LuckyScarf", Name = "Lucky Scarf", Slot = "Accessory", Rarity = "Common", Drop = 3, Desc = "Warm and a little bit lucky.", Stats = { IncomeMult = 0.05 } },
	{ Id = "BuilderBelt", Name = "Builder Belt", Slot = "Accessory", Rarity = "Uncommon", Price = 2500, ReqLevel = 8, Desc = "Your furniture works a bit harder.", Stats = { IncomeMult = 0.10 } },
	{ Id = "ArchitectGlasses", Name = "Architect Glasses", Slot = "Accessory", Rarity = "Rare", Drop = 20, Desc = "See where every coin can come from.", Stats = { IncomeMult = 0.20 } },
	{ Id = "ComfortCrown", Name = "Comfort Crown", Slot = "Accessory", Rarity = "Epic", Drop = 40, Desc = "A cozy house earns like a palace.", Stats = { IncomeMult = 0.35 } },

	{ Id = "CopperCoin", Name = "Copper Coin Charm", Slot = "Charm", Rarity = "Common", Drop = 4, Desc = "Gives your jar a little more room.", Stats = { JarSize = 0.10 } },
	{ Id = "PiggyCharm", Name = "Piggy Charm", Slot = "Charm", Rarity = "Uncommon", Price = 2000, ReqLevel = 6, Desc = "A tiny piggy bank for your jar.", Stats = { JarSize = 0.20 } },
	{ Id = "VaultKey", Name = "Vault Key", Slot = "Charm", Rarity = "Rare", Drop = 25, Desc = "Opens a much bigger jar.", Stats = { JarSize = 0.40 } },
	{ Id = "HeartOfHome", Name = "Heart of Home", Slot = "Charm", Rarity = "Epic", Drop = 45, Desc = "The warmest charm in the house.", Stats = { JarSize = 0.60, CoinMult = 0.05 } },

	-- Evolved gear (only by evolving; see Equipment.Evolutions)
	{ Id = "SilverBasket", Name = "Silver Basket", Slot = "Tool", Rarity = "Rare", Desc = "The old basket, polished and reinforced.", Stats = { CoinMult = 0.14 } },
	{ Id = "SilkScarf", Name = "Silk Scarf", Slot = "Accessory", Rarity = "Rare", Desc = "Lucky and now beautifully soft.", Stats = { IncomeMult = 0.14 } },
	{ Id = "SilverCoinCharm", Name = "Silver Coin Charm", Slot = "Charm", Rarity = "Rare", Desc = "A shiny charm with real room inside.", Stats = { JarSize = 0.28 } },
	{ Id = "RoyalScoop", Name = "Royal Scoop", Slot = "Tool", Rarity = "Legendary", Desc = "A scoop fit for a coin king.", Stats = { CoinMult = 0.30 } },
	{ Id = "MasterGlasses", Name = "Master Glasses", Slot = "Accessory", Rarity = "Legendary", Desc = "Every room becomes a money maker.", Stats = { IncomeMult = 0.30 } },
	{ Id = "GrandVaultKey", Name = "Grand Vault Key", Slot = "Charm", Rarity = "Legendary", Desc = "Opens the biggest jar in town.", Stats = { JarSize = 0.60 } },
	{ Id = "CosmicHarvester", Name = "Cosmic Harvester", Slot = "Tool", Rarity = "Mythic", Desc = "Harvests coins from the stars.", Stats = { CoinMult = 0.50 } },
	{ Id = "ImperialCrown", Name = "Imperial Crown", Slot = "Accessory", Rarity = "Mythic", Desc = "The house earns like an empire.", Stats = { IncomeMult = 0.50 } },
	{ Id = "HeartOfEverything", Name = "Heart of Everything", Slot = "Charm", Rarity = "Mythic", Desc = "Every home starts with this heart.", Stats = { JarSize = 0.90, CoinMult = 0.08 } },
}

-- Evolution: item must be at ItemLevel, player at PlayerLevel, and you pay Coins + Stones. The new item
-- (keeps its slot, worn state and lock) at item level EvolveStartLevel, so it is always better than the old item. Rarity jumps: Common -> Rare, Rare -> Legendary, Epic -> Mythic.
Equipment.Evolutions = {
	RustyBasket = { To = "SilverBasket", ItemLevel = 10, PlayerLevel = 12, Coins = 2000, Stones = 20 },
	LuckyScarf = { To = "SilkScarf", ItemLevel = 10, PlayerLevel = 12, Coins = 2000, Stones = 20 },
	CopperCoin = { To = "SilverCoinCharm", ItemLevel = 10, PlayerLevel = 12, Coins = 2000, Stones = 20 },
	GoldenScoop = { To = "RoyalScoop", ItemLevel = 10, PlayerLevel = 30, Coins = 8000, Stones = 40 },
	ArchitectGlasses = { To = "MasterGlasses", ItemLevel = 10, PlayerLevel = 30, Coins = 8000, Stones = 40 },
	VaultKey = { To = "GrandVaultKey", ItemLevel = 10, PlayerLevel = 30, Coins = 8000, Stones = 40 },
	StarHarvester = { To = "CosmicHarvester", ItemLevel = 10, PlayerLevel = 50, Coins = 25000, Stones = 80 },
	ComfortCrown = { To = "ImperialCrown", ItemLevel = 10, PlayerLevel = 50, Coins = 25000, Stones = 80 },
	HeartOfHome = { To = "HeartOfEverything", ItemLevel = 10, PlayerLevel = 50, Coins = 25000, Stones = 80 },
}

-- Enhancement Stones: 2 per player level reward (+1 per 10 levels) and a coin shop
Equipment.StonePrice = 300
Equipment.MaxStones = 999
function Equipment.StonesForLevel(level: number): number
	if level < 2 then
		return 0
	end
	return 2 + level // 10
end

Equipment.ById = {}
Equipment.DropList = {} -- sorted: { Level, Id }
for _, def in Equipment.Items do
	Equipment.ById[def.Id] = def
	if def.Drop then
		table.insert(Equipment.DropList, { Level = def.Drop, Id = def.Id })
	end
end
table.sort(Equipment.DropList, function(a, b)
	return a.Level < b.Level
end)
for fromId, evo in Equipment.Evolutions do
	local target = Equipment.ById[evo.To]
	if target then
		target.EvolvedFrom = fromId
	end
end

Equipment.EvolveStartLevel = 5

-- Cost to raise an item from level `level` to level + 1: coins + stones (nil at max level)
function Equipment.UpgradeCost(def, level: any)
	local lv = Equipment.ClampLevel(level)
	if lv >= Equipment.MaxLevel then
		return nil
	end
	local rar = Equipment.RarityIndex[def.Rarity]
	return {
		Coins = math.floor(80 * lv ^ 1.5 * (0.6 + 0.4 * rar)),
		Stones = 1 + lv // 3,
	}
end

-- One star per 3 item levels (visual milestone marker)
function Equipment.Stars(level: any): string
	return string.rep("*", Equipment.ClampLevel(level) // 3)
end

function Equipment.ClampLevel(level: any): number
	return math.clamp(math.floor(tonumber(level) or 1), 1, Equipment.MaxLevel)
end

-- Each item level adds +10% to the item's base stats (Lv 10 = x1.9)
function Equipment.LevelScale(level: any): number
	return 1 + 0.10 * (Equipment.ClampLevel(level) - 1)
end

-- Stats of one item at an item level: { CoinMult = 0.05, ... }
function Equipment.StatsOf(def, level: any)
	local out = {}
	local scale = Equipment.LevelScale(level)
	for stat, value in def.Stats do
		out[stat] = value * scale
	end
	return out
end

-- Total bonus of one stat from everything the player has equipped. data = the saved player data table.
function Equipment.Bonus(data, stat: string): number
	if type(data) ~= "table" or type(data.Equipment) ~= "table" then
		return 0
	end
	local r = data.Equipment
	if type(r.Items) ~= "table" or type(r.Equipped) ~= "table" then
		return 0
	end
	local total = 0
	for _, slot in Equipment.Slots do
		local uid = r.Equipped[slot]
		local item = uid ~= nil and r.Items[uid] or nil
		local def = type(item) == "table" and Equipment.ById[item.Id] or nil
		if def and def.Slot == slot then
			local value = def.Stats[stat]
			if value then
				total += value * Equipment.LevelScale(item.Lv)
			end
		end
	end
	return total
end

function Equipment.SellValue(def): number
	if def.Price then
		return math.floor(def.Price * 0.4)
	end
	return Equipment.RarityById[def.Rarity].Sell
end

-- The next item the player will get from a level reward (nil if none left)
function Equipment.NextDrop(claimedLevel: any)
	local lv = tonumber(claimedLevel) or 1
	for _, drop in Equipment.DropList do
		if drop.Level > lv then
			return drop.Level, Equipment.ById[drop.Id]
		end
	end
	return nil, nil
end

function Equipment.SourceText(def): string
	if def.EvolvedFrom then
		return `Evolved from {Equipment.ById[def.EvolvedFrom].Name}`
	end
	if def.Drop then
		return `Reward for reaching player level {def.Drop}`
	end
	if def.Price then
		return `Gear shop: {def.Price} coins (player level {def.ReqLevel})`
	end
	return "Special reward"
end

-- "+5% Coin earnings"
function Equipment.StatLine(stat: string, value: number): string
	local pct = math.floor(value * 1000 + 0.5) / 10
	return `{pct >= 0 and "+" or ""}{pct}% {Equipment.StatNames[stat]}`
end

return Equipment
