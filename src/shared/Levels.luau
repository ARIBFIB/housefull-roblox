--!nonstrict
-- Levels (change37): Player Level + XP. Shared; SERVER XP aur inaam deta hai, client sirf dikhata hai.
-- Level kabhi rebirth par reset nahi hota (permanent). Har level ka inaam ek baar claim hota hai.
-- Level ka asli faida: har level par coin multiplier me +0.5% (ADD hota hai, multiply nahi) + coins/gems inaam.

local Levels = {}

Levels.MaxLevel = 50
Levels.CoinBonusPerLevel = 0.005 -- Level 50 par +24.5%

-- XP kis kaam par kitna milta hai (QuestEvents ke kinds). Order = UI me dikhane ka order.
Levels.XP = { Job = 20, Buy = 6, Place = 4, Coin = 1 }
Levels.XPOrder = { "Job", "Buy", "Place", "Coin" }

function Levels.Clamp(level: any): number
	return math.clamp(math.floor(tonumber(level) or 1), 1, Levels.MaxLevel)
end

-- Level `level` se `level + 1` tak jane ke liye kitna XP (max level par 0)
function Levels.XpFor(level: any): number
	local lv = Levels.Clamp(level)
	if lv >= Levels.MaxLevel then
		return 0
	end
	return math.max(50, math.floor(50 * 1.1 ^ (lv - 1) / 5 + 0.5) * 5)
end

-- Is level tak pohnchne par coin multiplier me kitna add hota hai
function Levels.CoinBonus(level: any): number
	return (Levels.Clamp(level) - 1) * Levels.CoinBonusPerLevel
end

-- Level `level` par pohnchne ka inaam. Level 1 muft hai (koi inaam nahi). Coins raw (multiplier nahi lagta).
function Levels.Reward(level: any)
	local lv = Levels.Clamp(level)
	if lv < 2 then
		return { Coins = 0, Gems = 0 }
	end
	local gems = 0
	if lv % 5 == 0 then
		gems = 5 + (lv // 10) * 5
	end
	return { Coins = 100 * lv, Gems = gems }
end

return Levels
