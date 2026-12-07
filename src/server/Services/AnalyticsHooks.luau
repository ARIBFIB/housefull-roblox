--!nonstrict
-- AnalyticsHooks (change34): Roblox Analytics (Creator Dashboard) ke liye events. Gameplay code ko nahi chhedta:
-- DataService ke 4 functions ko wrap karta hai aur QuestEvents sunta hai. Har cheez pcall me: fail ho to game par asar nahi.
--
-- API (Roblox docs se verify): AnalyticsService:LogEconomyEvent(player, flowType, currencyType, amount, endingBalance, transactionType)
--   LogCustomEvent(player, eventName, value)   LogOnboardingFunnelStepEvent(player, step, stepName)
-- Volume bachane ke liye economy aur activity events har 60 sec me jama (aggregate) karke bheje jate hain.
--
-- Economy:  Coins/Gems  Source -> "Gameplay"   Sink -> "Shop"
-- Funnel :  1 Joined Game, 2 First Purchase, 3 First Placement, 4 First Job (har step umr bhar me ek hi baar)
-- Custom :  "Act_Buy", "Act_Place", "Act_Job", "Act_Coin" (kitni dafa, har minute ka total)
--
-- Note: rebirth me saare coins TrySpend se kat-te hain, wo bhi "Coins Sink / Shop" me ginta hai (dashboard me ek bada sink dikhega).

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local QuestEvents = require(script.Parent.QuestEvents)

local AnalyticsHooks = {}

local FLUSH_SECONDS = 60
local STEP_BY_KIND = {
	Buy = { 2, "First Purchase" },
	Place = { 3, "First Placement" },
	Job = { 4, "First Job" },
}

local DataService
local eco = {} -- [Player] = { CoinsSource, CoinsSink, GemsSource, GemsSink }
local acts = {} -- [Player] = { [kind] = count }

local function ecoOf(player: Player)
	local e = eco[player]
	if not e then
		e = { CoinsSource = 0, CoinsSink = 0, GemsSource = 0, GemsSink = 0 }
		eco[player] = e
	end
	return e
end

local function logEconomy(player: Player, flow: string, currency: string, amount: number, balance: number, txType: string)
	amount = math.floor(amount)
	if amount <= 0 then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			Enum.AnalyticsEconomyFlowType[flow],
			currency,
			amount,
			math.max(0, math.floor(balance)),
			Enum.AnalyticsEconomyTransactionType[txType].Name
		)
	end)
end

local function flush(player: Player)
	local e = eco[player]
	if e then
		eco[player] = nil
		local okC, coins = pcall(DataService.GetCoins, player)
		local okG, gems = pcall(DataService.GetGems, player)
		coins = if okC then coins else 0
		gems = if okG then gems else 0
		logEconomy(player, "Source", "Coins", e.CoinsSource, coins, "Gameplay")
		logEconomy(player, "Sink", "Coins", e.CoinsSink, coins, "Shop")
		logEconomy(player, "Source", "Gems", e.GemsSource, gems, "Gameplay")
		logEconomy(player, "Sink", "Gems", e.GemsSink, gems, "Shop")
	end
	local a = acts[player]
	if a then
		acts[player] = nil
		for kind, count in a do
			pcall(function()
				AnalyticsService:LogCustomEvent(player, "Act_" .. kind, count)
			end)
		end
	end
end

local function funnelStep(player: Player, number: number, name: string)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	if type(data.Analytics) ~= "table" then
		data.Analytics = {}
	end
	if type(data.Analytics.Steps) ~= "table" then
		data.Analytics.Steps = {}
	end
	local key = "s" .. number
	if data.Analytics.Steps[key] then
		return
	end
	data.Analytics.Steps[key] = true
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, number, name)
	end)
end

function AnalyticsHooks.Init(dataService)
	DataService = dataService

	local baseAddCoins = DataService.AddCoins
	DataService.AddCoins = function(player, amount, raw)
		local gained = baseAddCoins(player, amount, raw)
		if type(gained) == "number" and gained > 0 then
			ecoOf(player).CoinsSource += gained
		end
		return gained
	end

	local baseTrySpend = DataService.TrySpend
	DataService.TrySpend = function(player, amount)
		local ok = baseTrySpend(player, amount)
		if ok and type(amount) == "number" and amount > 0 then
			ecoOf(player).CoinsSink += amount
		end
		return ok
	end

	local baseAddGems = DataService.AddGems
	DataService.AddGems = function(player, amount)
		local result = baseAddGems(player, amount)
		if type(amount) == "number" and amount > 0 then
			ecoOf(player).GemsSource += amount
		end
		return result
	end

	local baseTrySpendGems = DataService.TrySpendGems
	DataService.TrySpendGems = function(player, amount)
		local ok = baseTrySpendGems(player, amount)
		if ok and type(amount) == "number" and amount > 0 then
			ecoOf(player).GemsSink += amount
		end
		return ok
	end

	QuestEvents.Event:Connect(function(player, kind, amount)
		if typeof(player) ~= "Instance" or type(kind) ~= "string" then
			return
		end
		local a = acts[player]
		if not a then
			a = {}
			acts[player] = a
		end
		a[kind] = (a[kind] or 0) + (tonumber(amount) or 1)
		local step = STEP_BY_KIND[kind]
		if step then
			funnelStep(player, step[1], step[2])
		end
	end)

	DataService.OnLoaded(function(player)
		funnelStep(player, 1, "Joined Game")
	end)

	Players.PlayerRemoving:Connect(function(player)
		flush(player)
	end)

	task.spawn(function()
		while true do
			task.wait(FLUSH_SECONDS)
			for _, player in Players:GetPlayers() do
				flush(player)
			end
		end
	end)
end

return AnalyticsHooks