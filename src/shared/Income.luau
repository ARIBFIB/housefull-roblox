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

-- change29: naye items ka income (coins/sec). Payback ~4-5 min; premium (gems) items zyada kamate hain.
Income.PerSecond.Desk = 0.40
Income.PerSecond.Wardrobe = 0.70
Income.PerSecond.Fridge = 1.05
Income.PerSecond.FishTank = 1.80
Income.PerSecond.CrystalLamp = 0.90
Income.PerSecond.RoyalArmchair = 2.20
Income.PerSecond.GoldenPiano = 5.00

-- change32: garden + winter items
Income.PerSecond.Bench = 0.28
Income.PerSecond.FlowerBed = 0.50
Income.PerSecond.Birdbath = 0.90
Income.PerSecond.Snowman = 2.50
Income.PerSecond.WinterTree = 3.00

-- change11 (Module 49): Content Pack 1 income (coins/sec). Coin items ~4-5 min payback, gem items zyada kamate hain.
Income.PerSecond.Armchair = 0.27
Income.PerSecond.CoffeeTable = 0.21
Income.PerSecond.Rug = 0.14
Income.PerSecond.FloorLamp = 0.17
Income.PerSecond.SideTable = 0.11
Income.PerSecond.Ottoman = 0.15
Income.PerSecond.BeanBag = 0.2
Income.PerSecond.Bookcase = 0.48
Income.PerSecond.Fireplace = 1.67
Income.PerSecond.Piano = 3.33
Income.PerSecond.Mirror = 0.26
Income.PerSecond.Nightstand = 0.14
Income.PerSecond.Dresser = 0.42
Income.PerSecond.BunkBed = 1.15
Income.PerSecond.Stove = 0.91
Income.PerSecond.DiningTable = 0.79
Income.PerSecond.KitchenIsland = 1.4
Income.PerSecond.CoffeeMachine = 0.55
Income.PerSecond.WashingMachine = 1.06
Income.PerSecond.ComputerDesk = 0.97
Income.PerSecond.GamingPC = 2.96
Income.PerSecond.Telescope = 2.33
Income.PerSecond.Arcade = 5.19
Income.PerSecond.Mailbox = 0.12
Income.PerSecond.Gnome = 0.18
Income.PerSecond.Tree = 0.61
Income.PerSecond.Hedge = 0.36
Income.PerSecond.Grill = 1.15
Income.PerSecond.Hammock = 0.91
Income.PerSecond.Swing = 1.83
Income.PerSecond.Trampoline = 1.5
Income.PerSecond.Fountain = 2.17
Income.PerSecond.NeonSign = 1.5
Income.PerSecond.Chandelier = 3.38
Income.PerSecond.Throne = 4.5
Income.PerSecond.GiantAquarium = 5.25
Income.PerSecond.HotTub = 6.75
Income.PerSecond.SpaceBed = 8.25
Income.PerSecond.Aquapark = 9.75

return Income
