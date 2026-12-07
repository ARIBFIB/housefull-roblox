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

Jobs.LevelThresholds = { 0, 5, 15, 30, 60, 100, 150, 210, 280, 360, 450, 550, 670, 800, 950, 1120, 1300, 1500, 1750, 2000 }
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
	-- change12: level 6 tak +10% per level, uske baad +5% per level (level 20 = x2.2)
	return 1 + math.min(level - 1, 5) * Jobs.PayBonusPerLevel + math.max(level - 6, 0) * 0.05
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

-- change12 (Module 50): 8 naye jobs. Sab server me data se chalte hain (JobService Defs + Stations padhta hai).
--   Mode "Near": station ke aas-paas targets (Spread). Mode "Far": door door targets (MinDistance).
Jobs.Defs.Fishing = {
	Name = "Fishing",
	Mode = "Near",
	Count = 8,
	Spread = 35,
	Time = 55,
	Radius = 4.5,
	RewardPerTarget = 9,
	CompleteReward = 35,
	Objective = "Catch the fish: {collected}/{total}",
	Color = Color3.fromRGB(80, 170, 230),
	ShowDistance = false,
}
Jobs.Defs.Cooking = {
	Name = "Cooking Rush",
	Mode = "Near",
	Count = 6,
	Spread = 25,
	Time = 45,
	Radius = 4.5,
	RewardPerTarget = 14,
	CompleteReward = 45,
	Objective = "Serve the dishes: {collected}/{total}",
	Color = Color3.fromRGB(255, 190, 80),
	ShowDistance = false,
}
Jobs.Defs.WindowWash = {
	Name = "Window Washing",
	Mode = "Near",
	Count = 9,
	Spread = 40,
	Time = 60,
	Radius = 4.5,
	RewardPerTarget = 10,
	CompleteReward = 40,
	Objective = "Wash the windows: {collected}/{total}",
	Color = Color3.fromRGB(120, 220, 240),
	ShowDistance = false,
}
Jobs.Defs.PostalRoute = {
	Name = "Postal Route",
	Mode = "Near",
	Count = 10,
	Spread = 45,
	Time = 65,
	Radius = 4.5,
	RewardPerTarget = 7,
	CompleteReward = 40,
	Objective = "Drop the letters: {collected}/{total}",
	Color = Color3.fromRGB(230, 90, 90),
	ShowDistance = false,
}
Jobs.Defs.PetWalk = {
	Name = "Pet Walking",
	Mode = "Near",
	Count = 8,
	Spread = 50,
	Time = 60,
	Radius = 4.5,
	RewardPerTarget = 10,
	CompleteReward = 50,
	Objective = "Walk the dogs: {collected}/{total}",
	Color = Color3.fromRGB(200, 150, 110),
	ShowDistance = false,
}
Jobs.Defs.TaxiRide = {
	Name = "Taxi Ride",
	Mode = "Far",
	Count = 3,
	MinDistance = 80,
	Time = 75,
	Radius = 6,
	RewardPerTarget = 18,
	CompleteReward = 120,
	Objective = "Drop the passengers: {collected}/{total}",
	Color = Color3.fromRGB(255, 220, 60),
	ShowDistance = true,
}
Jobs.Defs.Photographer = {
	Name = "Photo Shoot",
	Mode = "Far",
	Count = 3,
	MinDistance = 90,
	Time = 70,
	Radius = 6,
	RewardPerTarget = 25,
	CompleteReward = 100,
	Objective = "Take the photos: {collected}/{total}",
	Color = Color3.fromRGB(190, 120, 255),
	ShowDistance = true,
}
Jobs.Defs.TreasureHunt = {
	Name = "Treasure Hunt",
	Mode = "Far",
	Count = 4,
	MinDistance = 100,
	Time = 85,
	Radius = 6,
	RewardPerTarget = 30,
	CompleteReward = 200,
	Objective = "Find the treasure: {collected}/{total}",
	Color = Color3.fromRGB(240, 200, 70),
	ShowDistance = true,
}

local function station(jobId, x, z, color, title, blurb, action)
	table.insert(Jobs.Stations, { JobId = jobId, Position = Vector3.new(x, 0, z), Color = color, Title = title, Blurb = blurb, Action = action })
end
station("Fishing", 0, -45, Color3.fromRGB(80, 170, 230), "Fishing Dock", "8 fish, 9 coins each", "Start fishing")
station("Cooking", 0, 35, Color3.fromRGB(255, 190, 80), "Street Kitchen", "Serve 6 dishes fast", "Start cooking")
station("WindowWash", 0, 80, Color3.fromRGB(120, 220, 240), "Window Cleaners", "9 windows, 10 coins each", "Start washing")
station("PostalRoute", -100, 20, Color3.fromRGB(230, 90, 90), "Post Office", "10 letters to drop", "Start route")
station("PetWalk", -100, 70, Color3.fromRGB(200, 150, 110), "Pet Care", "Walk 8 dogs", "Start walking")
station("TaxiRide", 100, 20, Color3.fromRGB(255, 220, 60), "Taxi Stand", "3 far rides, 120 bonus", "Start rides")
station("Photographer", 100, 70, Color3.fromRGB(190, 120, 255), "Photo Studio", "3 far photo spots", "Start shoot")
station("TreasureHunt", 0, -5, Color3.fromRGB(240, 200, 70), "Treasure Map", "4 far chests, big pay", "Start hunt")
return Jobs