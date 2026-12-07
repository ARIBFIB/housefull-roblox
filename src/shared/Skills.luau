--!nonstrict
-- Skills (change4): Skill Tree. Shared; SERVER points aur ranks decide karta hai, client sirf dikhata hai.
-- Points: Player Level 2 se har level par 1 point (level L par L - 1 total). Rebirth par reset nahi hota.
-- Stat ka matlab (jahan lagta hai):
--   CoinMult   -> DataService.GetMultiplier me ADD (SkillService)
--   XPMult     -> LevelService: XP * (1 + bonus)
--   IncomeMult -> IncomeService: furniture income
--   JarSize    -> IncomeService: Income Jar ki capacity
--   SellBonus  -> FurnitureService: bechne ka refund (max price ka 60%)
--   Discount   -> FurnitureService: coin furniture ki khareed (max 15% sasta)

local Levels = require(script.Parent.Levels)

local Skills = {}

Skills.RespecGems = 20 -- pehla respec muft, uske baad itne gems
Skills.RankCosts = { 1, 1, 2, 2, 3 } -- rank 1..5 ke points

Skills.Branches = {
	{ Id = "Collector", Name = "Collector", Desc = "Coins and XP from everything you do", Color = Color3.fromRGB(255, 190, 50) },
	{ Id = "Builder", Name = "Builder", Desc = "Your house earns more", Color = Color3.fromRGB(120, 200, 255) },
	{ Id = "Trader", Name = "Trader", Desc = "Better deals on furniture", Color = Color3.fromRGB(120, 230, 140) },
}

Skills.List = {
	{ Id = "SharpEyes", Branch = "Collector", Name = "Sharp Eyes", Desc = "You spot more coins in everything you collect.", Stat = "CoinMult", Per = 0.02, Max = 5, Sign = "+", Label = "coin earnings" },
	{ Id = "QuickLearner", Branch = "Collector", Name = "Quick Learner", Desc = "Every job and purchase teaches you a little more.", Stat = "XPMult", Per = 0.05, Max = 5, Sign = "+", Label = "XP" },
	{ Id = "BusyFurniture", Branch = "Builder", Name = "Busy Furniture", Desc = "Your furniture works a bit harder.", Stat = "IncomeMult", Per = 0.04, Max = 5, Sign = "+", Label = "house income" },
	{ Id = "BigJar", Branch = "Builder", Name = "Big Jar", Desc = "The Income Jar holds more coins.", Stat = "JarSize", Per = 0.05, Max = 5, Sign = "+", Label = "jar size" },
	{ Id = "Haggler", Branch = "Trader", Name = "Haggler", Desc = "Sell spare furniture for more coins.", Stat = "SellBonus", Per = 0.04, Max = 5, Sign = "+", Label = "sell refund" },
	{ Id = "BargainHunter", Branch = "Trader", Name = "Bargain Hunter", Desc = "Coin furniture costs a little less.", Stat = "Discount", Per = 0.03, Max = 5, Sign = "-", Label = "furniture price" },
}

Skills.ById = {}
for _, def in Skills.List do
	Skills.ById[def.Id] = def
end

-- `rank` wala rank kharidne ke points (rank 1 se shuru)
function Skills.RankCost(rank: number): number
	return Skills.RankCosts[rank] or Skills.RankCosts[#Skills.RankCosts]
end

-- Is level tak kul kitne points milte hain
function Skills.PointsFor(level: any): number
	return math.max(0, Levels.Clamp(level) - 1)
end

-- Ranks table me kitne points kharch hue
function Skills.Spent(ranks): number
	if type(ranks) ~= "table" then
		return 0
	end
	local total = 0
	for _, def in Skills.List do
		local r = tonumber(ranks[def.Id]) or 0
		if r ~= r then
			r = 0
		end
		for rank = 1, math.clamp(math.floor(r), 0, def.Max) do
			total += Skills.RankCost(rank)
		end
	end
	return total
end

-- Is stat ka kul bonus (0.1 = 10%). data.Skills.Ranks se padhta hai; data nil ho to 0.
function Skills.Bonus(data, stat: string): number
	local s = type(data) == "table" and data.Skills
	local ranks = type(s) == "table" and s.Ranks
	if type(ranks) ~= "table" then
		return 0
	end
	local total = 0
	for _, def in Skills.List do
		if def.Stat == stat then
			local r = tonumber(ranks[def.Id]) or 0
			if r == r then
				total += def.Per * math.clamp(math.floor(r), 0, def.Max)
			end
		end
	end
	return total
end

-- UI ke liye: "+4% coin earnings"
function Skills.Text(def, rank: number): string
	if rank <= 0 then
		return "no bonus yet"
	end
	return `{def.Sign}{math.floor(def.Per * rank * 100 + 0.5)}% {def.Label}`
end

return Skills
