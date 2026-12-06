--!nonstrict
-- Bank (change25): shared numbers. Server asli kaam karta hai, client sirf dikhata hai.
-- Loan: flat fee, koi compound interest nahi. Late repayment par koi penalty nahi (sirf reputation +1 nahi milta).

local Bank = {}

Bank.FeePercent = 0.05 -- flat, ek hi baar
Bank.InterestRate = 0.005 -- balance par roz (0.5%)
Bank.InterestMax = 25 -- ek payout me max coins
Bank.InterestEvery = 86400 -- 24 ghante (offline ka jama nahi hota, sirf ek payout)
Bank.MaxBalance = 10000000
Bank.AutoShare = 0.10 -- earned coins ka hissa jo loan me jata hai (agar Auto ON ho)
Bank.LoanSeconds = 3 * 86400 -- is se pehle repay karo to reputation +1
Bank.HistoryMax = 30
Bank.ChoreReward = 25
Bank.ChoreCooldown = 90

-- Rep = tier kholne ke liye zaroori reputation (reputation = on-time loans + house level - 1)
Bank.Tiers = {
	{ Id = "Small", Name = "Small Loan", Amount = 500, Rep = 0 },
	{ Id = "Medium", Name = "Medium Loan", Amount = 2500, Rep = 3 },
	{ Id = "Large", Name = "Large Loan", Amount = 10000, Rep = 8 },
}

Bank.ById = {}
for _, tier in Bank.Tiers do
	Bank.ById[tier.Id] = tier
end

function Bank.Fee(amount: number): number
	return math.floor(amount * Bank.FeePercent + 0.5)
end

-- Loan lene par kitna wapas dena hai
function Bank.Owed(tier): number
	return tier.Amount + Bank.Fee(tier.Amount)
end

function Bank.Interest(balance: number): number
	return math.min(Bank.InterestMax, math.floor(balance * Bank.InterestRate))
end

return Bank