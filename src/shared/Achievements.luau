--!nonstrict
-- Achievement list. Shared so the UI can show it; the SERVER checks and pays.
-- Stat: Coin / Job / Buy / Place are lifetime counters, HouseLevel and Rebirths are read from player data.

local Achievements = {}

Achievements.List = {
	{ Id = "coins1", Title = "Coin Collector", Stat = "Coin", Goal = 100, Coins = 50 },
	{ Id = "coins2", Title = "Coin Hoarder", Stat = "Coin", Goal = 1000, Coins = 300, Gems = 2 },
	{ Id = "coins3", Title = "Gold Rush", Stat = "Coin", Goal = 5000, Coins = 1000, Gems = 5 },

	{ Id = "jobs1", Title = "Hard Worker", Stat = "Job", Goal = 5, Coins = 100 },
	{ Id = "jobs2", Title = "Job Master", Stat = "Job", Goal = 25, Coins = 500, Gems = 3 },

	{ Id = "buy1", Title = "Shopper", Stat = "Buy", Goal = 5, Coins = 100 },
	{ Id = "buy2", Title = "Furniture Fan", Stat = "Buy", Goal = 25, Coins = 400, Gems = 2 },

	{ Id = "place1", Title = "Interior Designer", Stat = "Place", Goal = 10, Coins = 150 },
	{ Id = "place2", Title = "Home Stylist", Stat = "Place", Goal = 40, Coins = 600, Gems = 3 },

	{ Id = "house2", Title = "Cozy Home", Stat = "HouseLevel", Goal = 2, Coins = 200 },
	{ Id = "house5", Title = "Mansion Owner", Stat = "HouseLevel", Goal = 5, Coins = 3000, Gems = 10 },

	{ Id = "rebirth1", Title = "New Neighborhood", Stat = "Rebirths", Goal = 1, Coins = 500, Gems = 10 },

	-- change11 (Module 49): Content Pack 1 - zyada trophies (same 6 stats, bade goals)
	{ Id = "coins4", Title = "Coin Tycoon", Stat = "Coin", Goal = 15000, Coins = 3000, Gems = 8 },
	{ Id = "coins5", Title = "Coin Legend", Stat = "Coin", Goal = 50000, Coins = 8000, Gems = 15 },
	{ Id = "jobs3", Title = "Seasoned Worker", Stat = "Job", Goal = 60, Coins = 900, Gems = 4 },
	{ Id = "jobs4", Title = "City Hero", Stat = "Job", Goal = 150, Coins = 2500, Gems = 8 },
	{ Id = "jobs5", Title = "Job Legend", Stat = "Job", Goal = 400, Coins = 7000, Gems = 15 },
	{ Id = "buy3", Title = "Big Spender", Stat = "Buy", Goal = 60, Coins = 900, Gems = 3 },
	{ Id = "buy4", Title = "Mega Shopper", Stat = "Buy", Goal = 150, Coins = 2500, Gems = 8 },
	{ Id = "buy5", Title = "Collector", Stat = "Buy", Goal = 400, Coins = 7000, Gems = 15 },
	{ Id = "place3", Title = "Master Decorator", Stat = "Place", Goal = 100, Coins = 1200, Gems = 4 },
	{ Id = "place4", Title = "Dream Home", Stat = "Place", Goal = 250, Coins = 3500, Gems = 8 },
	{ Id = "place5", Title = "Architect", Stat = "Place", Goal = 600, Coins = 9000, Gems = 15 },
	{ Id = "house3", Title = "Family House", Stat = "HouseLevel", Goal = 3, Coins = 800, Gems = 3 },
	{ Id = "house4", Title = "Big House", Stat = "HouseLevel", Goal = 4, Coins = 1800, Gems = 5 },
	{ Id = "rebirth2", Title = "Second Home", Stat = "Rebirths", Goal = 2, Coins = 1500, Gems = 15 },
	{ Id = "rebirth3", Title = "Seasoned Mover", Stat = "Rebirths", Goal = 3, Coins = 3000, Gems = 20 },
	{ Id = "rebirth5", Title = "World Traveler", Stat = "Rebirths", Goal = 5, Coins = 8000, Gems = 35 },
	{ Id = "rebirth10", Title = "Housefull Legend", Stat = "Rebirths", Goal = 10, Coins = 25000, Gems = 100 },
}

Achievements.ById = {}
for _, a in Achievements.List do
	Achievements.ById[a.Id] = a
end

Achievements.StatText = {
	Coin = "Collect {n} coins",
	Job = "Complete {n} jobs",
	Buy = "Buy {n} furniture items",
	Place = "Place {n} furniture items",
	HouseLevel = "Upgrade your house to level {n}",
	Rebirths = "Rebirth {n} time(s)",
}

function Achievements.Describe(a): string
	return (string.gsub(Achievements.StatText[a.Stat] or "Reach {n}", "{n}", tostring(a.Goal)))
end

return Achievements