--!nonstrict
-- Daily quest pool. Every UTC day each of the 3 slots picks one quest from its list (same for all players).
-- Kinds: Coin (coins collected), Job (jobs completed), Place (furniture placed), Buy (furniture bought).

local Quests = {}

Quests.DayLength = 86400
Quests.AllClaimedGems = 3 -- bonus for claiming all three quests of the day

Quests.Slots = {
	{
		{ Kind = "Coin", Goal = 15, Title = "Collect 15 coins", Coins = 40 },
		{ Kind = "Coin", Goal = 40, Title = "Collect 40 coins", Coins = 100, Gems = 1 },
	},
	{
		{ Kind = "Job", Goal = 1, Title = "Complete 1 job", Coins = 60 },
		{ Kind = "Job", Goal = 3, Title = "Complete 3 jobs", Coins = 180, Gems = 2 },
	},
	{
		{ Kind = "Place", Goal = 2, Title = "Place 2 furniture items", Coins = 80 },
		{ Kind = "Buy", Goal = 1, Title = "Buy 1 furniture item", Coins = 50 },
	},
}

function Quests.ForDay(day: number)
	local list = {}
	for slot, variants in Quests.Slots do
		list[slot] = variants[((day + slot) % #variants) + 1]
	end
	return list
end

return Quests