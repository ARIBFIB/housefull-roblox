--!nonstrict
-- Onboarding steps. Kind matches the QuestEvents kinds: Coin, Buy, Place, Job.
-- Keep step 1 + 2 cheap: 5 coins = 25 coins = one Chair.

local Tutorial = {}

Tutorial.Steps = {
	{ Kind = "Coin", Goal = 5, Text = "Collect 5 gold coins around the city" },
	{ Kind = "Buy", Goal = 1, Text = "Press B (Shop) and buy a Chair" },
	{ Kind = "Place", Goal = 1, Text = "Press Place next to your Chair and put it in your house" },
	{ Kind = "Job", Goal = 1, Text = "Finish a job at a blue or green station" },
}

Tutorial.RewardCoins = 100
Tutorial.RewardGems = 2

return Tutorial