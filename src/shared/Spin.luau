--!nonstrict
-- Spin (change31): Daily Spin wheel. Shared; SERVER inaam chunta aur deta hai, client sirf dikhata hai.
-- Roz 1 FREE spin (UTC din, Daily ke saath badalta hai). Uske baad gems se, roz max MaxPaidPerDay.
-- Odds hamesha UI me dikhte hain. Weights ka total kuch bhi ho sakta hai (abhi 100).

local Spin = {}

Spin.DayLength = 86400
Spin.GemCost = 10
Spin.MaxPaidPerDay = 3

-- Kind: Coins | Gems | Boost (Minutes)
Spin.Prizes = {
	{ Name = "50 coins", Kind = "Coins", Amount = 50, Weight = 30 },
	{ Name = "100 coins", Kind = "Coins", Amount = 100, Weight = 25 },
	{ Name = "250 coins", Kind = "Coins", Amount = 250, Weight = 15 },
	{ Name = "500 coins", Kind = "Coins", Amount = 500, Weight = 8 },
	{ Name = "1 gem", Kind = "Gems", Amount = 1, Weight = 10 },
	{ Name = "3 gems", Kind = "Gems", Amount = 3, Weight = 5 },
	{ Name = "10 min Boost", Kind = "Boost", Minutes = 10, Weight = 6 },
	{ Name = "2,000 coins", Kind = "Coins", Amount = 2000, Weight = 1 },
}

function Spin.TotalWeight(): number
	local total = 0
	for _, prize in Spin.Prizes do
		total += prize.Weight
	end
	return total
end

function Spin.Percent(prize): number
	return math.floor(prize.Weight / Spin.TotalWeight() * 1000 + 0.5) / 10
end

return Spin