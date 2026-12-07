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

-- change32: naye jobs + job levels
Jobs.Defs.Gardening = {
	Name = "Gardening",
	Mode = "Near",
	Count = 10,
	Spread = 40,
	Time = 70,
	Radius = 4.5,
	RewardPerTarget = 8,
	CompleteReward = 30,
	Objective = "Water the flowers: {collected}/{total}",
	Color = Color3.fromRGB(90, 200, 170),
	ShowDistance = false,
}

Jobs.Defs.BikeDelivery = {
	Name = "Bike Delivery",
	Mode = "Far",
	Count = 2,
	MinDistance = 90,
	Time = 60,
	Radius = 6,
	RewardPerTarget = 20,
	CompleteReward = 90,
	Objective = "Deliver the parcels: {collected}/{total}",
	Color = Color3.fromRGB(255, 150, 60),
	ShowDistance = true,
}

-- Job level: jitne jobs poore kiye (data.JobsDone) utna level. Har level par pay +10% (server lagata hai).
-- change34: Workshop + Park jobs (wohi Near mechanic: station ke aas-paas targets)
Jobs.Defs.Workshop = {
	Name = "Workshop Repairs",
	Mode = "Near",
	Count = 6,
	Spread = 28,
	Time = 45,
	Radius = 4.5,
	RewardPerTarget = 12,
	CompleteReward = 40,
	Objective = "Fix the machines: {collected}/{total}",
	Color = Color3.fromRGB(240, 120, 90),
	ShowDistance = false,
}

Jobs.Defs.ParkCleanup = {
	Name = "Park Cleanup",
	Mode = "Near",
	Count = 12,
	Spread = 45,
	Time = 60,
	Radius = 4.5,
	RewardPerTarget = 6,
	CompleteReward = 45,
	Objective = "Pick up litter: {collected}/{total}",
	Color = Color3.fromRGB(130, 200, 90),
	ShowDistance = false,
}

Jobs.LevelThresholds = { 0, 5, 15, 30, 60, 100 }
Jobs.PayBonusPerLevel = 0.1

function Jobs.LevelFor(done: number): number
	local level = 1
	for i, need in Jobs.LevelThresholds do
		if done >= need then
			level = i
		end
	end
	return level
end

function Jobs.PayMult(level: number): number
	return 1 + (level - 1) * Jobs.PayBonusPerLevel
end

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

-- change32: naye stations
table.insert(Jobs.Stations, {
	JobId = "Gardening",
	Position = Vector3.new(-80, 0, -30),
	Color = Color3.fromRGB(90, 200, 170),
	Title = "Garden Crew",
	Blurb = "10 flowers, 8 coins each",
	Action = "Start gardening",
})
table.insert(Jobs.Stations, {
	JobId = "BikeDelivery",
	Position = Vector3.new(80, 0, -30),
	Color = Color3.fromRGB(255, 150, 60),
	Title = "Bike Couriers",
	Blurb = "2 far parcels, big pay",
	Action = "Start bike delivery",
})

-- change34: Workshop + Park stations
table.insert(Jobs.Stations, {
	JobId = "Workshop",
	Position = Vector3.new(45, 0, 60),
	Color = Color3.fromRGB(240, 120, 90),
	Title = "Workshop",
	Blurb = "Fix 6 machines fast",
	Action = "Start repairs",
})
table.insert(Jobs.Stations, {
	JobId = "ParkCleanup",
	Position = Vector3.new(-45, 0, 60),
	Color = Color3.fromRGB(130, 200, 90),
	Title = "Park Rangers",
	Blurb = "12 pieces of litter",
	Action = "Start cleanup",
})

return Jobs