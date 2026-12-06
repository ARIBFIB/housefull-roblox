--!nonstrict
-- Daily reward table. Shared so the UI can show it; the SERVER decides what is really given.
-- Day 7 is the big one. After day 7 the cycle starts again at day 1 (the streak keeps counting).

local Daily = {}

Daily.DayLength = 86400 -- a "day" is one UTC day

Daily.Rewards = {
	{ Coins = 50 },
	{ Coins = 75 },
	{ Coins = 100, Gems = 2 },
	{ Coins = 150 },
	{ Coins = 200, Gems = 3 },
	{ Coins = 300 },
	{ Coins = 500, Gems = 15 },
}

-- Which tile (1..7) a streak count lands on.
function Daily.CyclePosition(streak: number): number
	return ((math.max(streak, 1) - 1) % #Daily.Rewards) + 1
end

function Daily.RewardFor(streak: number)
	local reward = Daily.Rewards[Daily.CyclePosition(streak)]
	return { Coins = reward.Coins or 0, Gems = reward.Gems or 0 }
end

return Daily