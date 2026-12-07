--!nonstrict
-- SpinService (change31): Daily Spin. Data: data.Spin = { Day, FreeUsed, Paid }. Inaam server chunta hai.
-- Coins/gems/boost seedha DataService se (coins raw: multiplier nahi lagta). Spam guard + turant save.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spin = require(ReplicatedStorage.Shared.Spin)

local SpinService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock()
local rng = Random.new()

local function today(): number
	return math.floor(os.time() / Spin.DayLength)
end

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 1 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Spin) ~= "table" then
		data.Spin = { Day = 0, FreeUsed = false, Paid = 0 }
	end
	local rec = data.Spin
	local day = today()
	if rec.Day ~= day then
		rec.Day = day
		rec.FreeUsed = false
		rec.Paid = 0
	end
	rec.FreeUsed = rec.FreeUsed == true
	rec.Paid = math.clamp(math.floor(tonumber(rec.Paid) or 0), 0, Spin.MaxPaidPerDay)
	return rec
end

local function push(player: Player)
	local rec = record(player)
	if not rec then
		return
	end
	remotes.SpinState:FireClient(player, {
		CanFree = not rec.FreeUsed,
		PaidLeft = Spin.MaxPaidPerDay - rec.Paid,
		GemCost = Spin.GemCost,
		SecondsLeft = (today() + 1) * Spin.DayLength - os.time(),
	})
end

local function roll(): number
	local pick = rng:NextNumber(0, Spin.TotalWeight())
	local acc = 0
	for index, prize in Spin.Prizes do
		acc += prize.Weight
		if pick < acc then
			return index
		end
	end
	return #Spin.Prizes
end

local function onSpin(player: Player)
	if tooFast(player) then
		return
	end
	local rec = record(player)
	if not rec then
		return
	end

	if not rec.FreeUsed then
		rec.FreeUsed = true
	else
		if rec.Paid >= Spin.MaxPaidPerDay then
			notify(player, "No spins left today. Come back tomorrow!")
			push(player)
			return
		end
		if not DataService.TrySpendGems(player, Spin.GemCost) then
			notify(player, `Not enough gems: one spin costs {Spin.GemCost}.`)
			return
		end
		rec.Paid += 1
	end

	local index = roll()
	local prize = Spin.Prizes[index]
	if prize.Kind == "Coins" then
		DataService.AddCoins(player, prize.Amount, true)
	elseif prize.Kind == "Gems" then
		DataService.AddGems(player, prize.Amount)
	elseif prize.Kind == "Boost" then
		DataService.AddBoostSeconds(player, prize.Minutes * 60)
	end

	remotes.SpinResult:FireClient(player, index)
	push(player)
	task.spawn(DataService.Save, player) -- crash par dobara spin na mile
end

function SpinService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "SpinState", "SpinResult", "SpinRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.SpinRequest.OnServerEvent:Connect(function(player, action)
		if action == "State" then
			if not tooFast(player) then
				push(player)
			end
		else
			onSpin(player)
		end
	end)

	DataService.OnLoaded(push)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return SpinService