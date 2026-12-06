--!nonstrict
-- Monetization catalog. Shared so the client can show names and prices; the SERVER decides everything.
--
-- HOW YOU EARN ROBUX (one-time setup):
--   1. Creator Hub > your experience > Monetization > Passes        : create each pass below, paste its ID.
--   2. Creator Hub > your experience > Monetization > Developer Products : create each product, paste its ID.
--   3. Id = 0 means "not set up yet": the item is shown in the store but cannot be bought.
--   4. Prices below are suggestions. Set the same Robux price in Creator Hub (the store shows these numbers).
-- Roblox keeps its marketplace fee; the rest is your income. Premium players also add to your payouts
-- (Premium Payouts) just by playing, so the Premium coin bonus below is worth keeping.

local Monetization = {}

-- Permanent upgrades (bought once). Bonus is ADDED to the coin multiplier (1 + 1.0 = x2).
Monetization.Passes = {
	DoubleCoins = {
		Id = 0,
		Name = "2x Coins",
		Price = 399,
		Bonus = 1.0,
		Desc = "Earn double coins from everything, forever.",
	},
	VIP = {
		Id = 0,
		Name = "VIP",
		Price = 799,
		Bonus = 0.25,
		Desc = "+25% coins forever and first access to new items.",
	},
}
-- Added by change10: the Income Jar empties into your wallet by itself
Monetization.Passes.AutoCollect = {
	Id = 0,
	Name = "Auto Collect",
	Price = 499,
	Bonus = 0,
	Desc = "Your Income Jar empties into your wallet automatically.",
}
Monetization.PassOrder = { "DoubleCoins", "VIP", "AutoCollect" }

-- Consumables (can be bought many times).  Kind = "Coins" | "Gems" | "Boost"
Monetization.Products = {
	Coins1 = { Id = 0, Name = "Pocket of Coins", Price = 49, Kind = "Coins", Amount = 500, Desc = "500 coins" },
	Coins2 = { Id = 0, Name = "Bag of Coins", Price = 149, Kind = "Coins", Amount = 2000, Desc = "2,000 coins (best for beginners)" },
	Coins3 = { Id = 0, Name = "Chest of Coins", Price = 399, Kind = "Coins", Amount = 6000, Desc = "6,000 coins" },
	Gems1 = { Id = 0, Name = "Handful of Gems", Price = 99, Kind = "Gems", Amount = 50, Desc = "50 gems" },
	Gems2 = { Id = 0, Name = "Pouch of Gems", Price = 349, Kind = "Gems", Amount = 200, Desc = "200 gems" },
	Boost30 = { Id = 0, Name = "30 min Boost", Price = 75, Kind = "Boost", Minutes = 30, Desc = "+50% coins for 30 minutes" },
}
Monetization.ProductOrder = { "Coins1", "Coins2", "Coins3", "Gems1", "Gems2", "Boost30" }

-- In-game spending of the premium currency (no Robux involved here)
Monetization.GemShop = {
	Boost15 = { Name = "15 min Boost", GemPrice = 20, Minutes = 15, Desc = "+50% coins for 15 minutes" },
}
Monetization.GemShopOrder = { "Boost15" }

-- Multiplier rules (all added together on top of x1)
Monetization.BoostBonus = 0.5 -- while a boost is active
Monetization.PremiumBonus = 0.1 -- Roblox Premium members
Monetization.MaxBoostMinutes = 240 -- boosts stack up to this much stored time

return Monetization
