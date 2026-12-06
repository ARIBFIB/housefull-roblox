--!nonstrict
-- Job definitions and station layout. Tweak rewards and timers here.
--   Mode "Far"  : target is placed far from the station (a delivery)
--   Mode "Near" : targets are scattered around the station (a cleanup)

local Jobs = {}

Jobs.Cooldown = 3 -- seconds between jobs
Jobs.StreakBonus = 5 -- extra coins per streak step
Jobs.MaxStreak = 5

Jobs.Defs = {
	Courier = {
		Name = "Courier",
		Mode = "Far",
		Count = 1,
		MinDistance = 70,
		Time = 50,
		Radius = 6,
		CompleteReward = 40,
		Objective = "Run to the blue beacon and deliver the package!",
		Color = Color3.fromRGB(70, 140, 255),
		ShowDistance = true,
	},
	Cleanup = {
		Name = "Cleanup",
		Mode = "Near",
		Count = 8,
		Spread = 45,
		Time = 60,
		Radius = 4.5,
		RewardPerTarget = 6,
		CompleteReward = 20,
		Objective = "Collect the trash: {collected}/{total}",
		Color = Color3.fromRGB(80, 220, 120),
		ShowDistance = false,
	},
}

Jobs.Stations = {
	{
		JobId = "Courier",
		Position = Vector3.new(45, 0, 15),
		Color = Color3.fromRGB(70, 140, 255),
		Title = "Courier Depot",
		Blurb = "Deliver fast, earn 40+",
		Action = "Start delivery",
	},
	{
		JobId = "Cleanup",
		Position = Vector3.new(-45, 0, 15),
		Color = Color3.fromRGB(80, 220, 120),
		Title = "Cleanup Crew",
		Blurb = "8 pieces of trash, 6 coins each",
		Action = "Start cleanup",
	},
}

return Jobs