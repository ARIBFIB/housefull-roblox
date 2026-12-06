--!nonstrict
-- DailyService: one reward per UTC day, streak resets if a day is missed.
-- The record lives inside the normal player data (data.Daily), so it saves with everything else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Daily = require(ReplicatedStorage.Shared.Daily)

local DailyService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() of the last remote call (spam guard)

local function today(): number
	return math.floor(os.time() / Daily.DayLength)
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Daily) ~= "table" then
		data.Daily = { LastDay = 0, Streak = 0 }
	end
	data.Daily.LastDay = tonumber(data.Daily.LastDay) or 0
	data.Daily.Streak = tonumber(data.Daily.Streak) or 0
	return data.Daily
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 1 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function push(player: Player)
	local rec = record(player)
	if not rec then
		return
	end
	local day = today()
	local canClaim = rec.LastDay < day
	local streak = rec.Streak
	if canClaim and rec.LastDay ~= day - 1 then
		streak = 0 -- missed a day: the streak starts over when they claim
	end
	local position = if canClaim then Daily.CyclePosition(streak + 1) else Daily.CyclePosition(streak)
	remotes.DailyState:FireClient(player, {
		CanClaim = canClaim,
		Streak = streak,
		Position = position,
		SecondsLeft = (day + 1) * Daily.DayLength - os.time(),
	})
end

local function onClaim(player: Player)
	if tooFast(player) then
		return
	end
	local rec = record(player)
	if not rec then
		return
	end
	local day = today()
	if rec.LastDay >= day then
		push(player) -- already claimed today: just refresh the client
		return
	end
	if rec.LastDay ~= day - 1 then
		rec.Streak = 0
	end
	rec.Streak += 1
	rec.LastDay = day

	local reward = Daily.RewardFor(rec.Streak)
	if reward.Coins > 0 then
		DataService.AddCoins(player, reward.Coins, true) -- fixed reward, not multiplied
	end
	if reward.Gems > 0 then
		DataService.AddGems(player, reward.Gems)
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and reward.Coins > 0 and remotes:FindFirstChild("CoinCollected") then
		remotes.CoinCollected:FireClient(player, reward.Coins, root.Position)
	end
	if remotes:FindFirstChild("Notify") then
		local text = `Daily reward! Day {rec.Streak}: +{reward.Coins} coins`
		if reward.Gems > 0 then
			text ..= ` and +{reward.Gems} gems`
		end
		remotes.Notify:FireClient(player, text)
	end

	push(player)
	task.spawn(DataService.Save, player) -- save right away so a crash cannot repeat the claim
end

function DailyService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "DailyState", "DailyClaim", "DailyRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.DailyClaim.OnServerEvent:Connect(onClaim)
	remotes.DailyRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	DataService.OnLoaded(push)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return DailyService