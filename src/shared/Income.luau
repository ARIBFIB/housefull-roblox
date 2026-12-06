--!nonstrict
-- Passive income numbers. Shared so the shop can show them; the SERVER does the real math.
-- Rule of thumb: every item pays itself back in about 4-5 minutes, bigger items slightly faster.

local Income = {}

-- Coins per second EARNED by one placed item (goes into the Income Jar)
Income.PerSecond = {
	Chair = 0.08,
	Plant = 0.10,
	Lamp = 0.13,
	Table = 0.20,
	Bookshelf = 0.28,
	Bed = 0.45,
	Sofa = 0.60,
	TVStand = 0.90,
}

Income.JarSeconds = 3600 -- the jar holds this many seconds of income (1 hour)
Income.OfflineMaxSeconds = 14400 -- offline time that counts (4 hours)
Income.OfflineFraction = 0.5 -- offline earns at 50% speed
Income.AutoCollectEvery = 15 -- seconds, for players with the Auto Collect pass

return Income
