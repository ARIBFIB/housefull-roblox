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