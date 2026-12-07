--!nonstrict
-- Missions (change5): Quests v2 = Weekly quests + Story missions. Shared; SERVER progress aur inaam deta hai.
-- Weekly: har UTC hafte me 3 slots, har slot ek variant chunta hai (sab players ke liye same).
-- Story: ek ke baad ek, permanent (rebirth par reset nahi). Kinds:
--   Counter kinds (QuestEvents se ginte hain): Coin, Job, Place, Buy, Upgrade (gear), Evolve (gear)
--   State kinds (data se padhe jate hain)    : Level (player level), House (house level), Rebirth (rebirths)

local Missions = {}

Missions.WeekLength = 604800
Missions.WeeklyBonusGems = 10 -- teeno weekly claim karne par

Missions.Counters = { Coin = true, Job = true, Place = true, Buy = true, Upgrade = true, Evolve = true }

Missions.WeeklySlots = {
	{
		{ Kind = "Coin", Goal = 300, Title = "Collect 300 coins", Coins = 600 },
		{ Kind = "Coin", Goal = 600, Title = "Collect 600 coins", Coins = 1200, Gems = 2 },
		{ Kind = "Coin", Goal = 450, Title = "Collect 450 coins", Coins = 900, Gems = 1 },
	},
	{
		{ Kind = "Job", Goal = 8, Title = "Complete 8 jobs", Coins = 800 },
		{ Kind = "Job", Goal = 15, Title = "Complete 15 jobs", Coins = 1500, Gems = 2 },
		{ Kind = "Job", Goal = 12, Title = "Complete 12 jobs", Coins = 1100, Gems = 1 },
	},
	{
		{ Kind = "Place", Goal = 10, Title = "Place 10 furniture items", Coins = 800 },
		{ Kind = "Buy", Goal = 6, Title = "Buy 6 furniture items", Coins = 900 },
		{ Kind = "Upgrade", Goal = 3, Title = "Upgrade your gear 3 times", Coins = 1000, Gems = 3 },
	},
}

function Missions.ForWeek(week: number)
	local list = {}
	for slot, variants in Missions.WeeklySlots do
		list[slot] = variants[((week + slot) % #variants) + 1]
	end
	return list
end

-- Story: har step ka inaam ek baar (claim par). Goal Counter ya State kind ke hisaab se.
Missions.Story = {
	{ Kind = "Coin", Goal = 30, Title = "Collect 30 coins", Coins = 100 },
	{ Kind = "Buy", Goal = 2, Title = "Buy 2 furniture items", Coins = 150 },
	{ Kind = "Place", Goal = 2, Title = "Place 2 furniture items", Coins = 200 },
	{ Kind = "Job", Goal = 3, Title = "Complete 3 jobs", Coins = 300, Gems = 1 },
	{ Kind = "Level", Goal = 5, Title = "Reach player level 5", Coins = 400, Gems = 2 },
	{ Kind = "Upgrade", Goal = 1, Title = "Upgrade a piece of gear", Coins = 500, Gems = 2 },
	{ Kind = "House", Goal = 2, Title = "Upgrade your house to level 2", Coins = 600, Gems = 3 },
	{ Kind = "Job", Goal = 15, Title = "Complete 15 jobs", Coins = 800 },
	{ Kind = "Level", Goal = 15, Title = "Reach player level 15", Coins = 1200, Gems = 5 },
	{ Kind = "Evolve", Goal = 1, Title = "Evolve a piece of gear", Coins = 2000, Gems = 8 },
	{ Kind = "Rebirth", Goal = 1, Title = "Do your first rebirth", Coins = 3000, Gems = 10 },
}

return Missions
