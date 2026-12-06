--!nonstrict
-- AchievementService: lifetime stats + milestone rewards. Stored in data.Ach (saves with player data).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Achievements = require(ReplicatedStorage.Shared.Achievements)
local QuestEvents = require(script.Parent.QuestEvents)

local AchievementService = {}

local DataService
local remotes
local announced = {} -- [Player] = { [id] = true } already announced / known complete
local pending = {} -- [Player] = true while a delayed push is scheduled
local lastRequest = {}

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil, nil
	end
	local rec = data.Ach
	if type(rec) ~= "table" then
		rec = { Stats = {}, Claimed = {} }
		data.Ach = rec
	end
	if type(rec.Stats) ~= "table" then
		rec.Stats = {}
	end
	if type(rec.Claimed) ~= "table" then
		rec.Claimed = {}
	end
	return rec, data
end

local function statValue(rec, data, stat: string): number
	if stat == "HouseLevel" then
		return data.HouseLevel or 1
	elseif stat == "Rebirths" then
		return data.Rebirths or 0
	end
	return rec.Stats[stat] or 0
end

local function notify(player: Player, text: string)
	if remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.5 then
		return true
	end
	lastRequest[player] = now
	return false
end

-- Marks completed achievements as known. Shows a toast for new ones unless silent. Returns how many were new.
local function announceNew(player: Player, silent: boolean?): number
	local rec, data = record(player)
	if not rec then
		return 0
	end
	announced[player] = announced[player] or {}
	local count = 0
	for _, a in Achievements.List do
		if not announced[player][a.Id] and statValue(rec, data, a.Stat) >= a.Goal then
			announced[player][a.Id] = true
			count += 1
			if not silent and not rec.Claimed[a.Id] then
				notify(player, `Achievement unlocked: {a.Title}! Open Trophies to claim.`)
			end
		end
	end
	return count
end

local function push(player: Player)
	local rec, data = record(player)
	if not rec then
		return
	end
	announceNew(player)
	local out = {}
	for i, a in Achievements.List do
		out[i] = {
			Id = a.Id,
			Title = a.Title,
			Desc = Achievements.Describe(a),
			Value = math.min(statValue(rec, data, a.Stat), a.Goal),
			Goal = a.Goal,
			Claimed = rec.Claimed[a.Id] == true,
			Coins = a.Coins or 0,
			Gems = a.Gems or 0,
		}
	end
	remotes.AchievementState:FireClient(player, out)
end

local function schedulePush(player: Player)
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(1, function()
		pending[player] = nil
		if player.Parent then
			push(player)
		end
	end)
end

local function onEvent(player: Player, kind: string, amount: number)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return
	end
	local rec = record(player)
	if not rec then
		return
	end
	rec.Stats[kind] = (rec.Stats[kind] or 0) + amount
	schedulePush(player)
end

local function onClaim(player: Player, id)
	if typeof(id) ~= "string" or tooFast(player) then
		return
	end
	local a = Achievements.ById[id]
	local rec, data = record(player)
	if not a or not rec then
		return
	end
	if rec.Claimed[id] or statValue(rec, data, a.Stat) < a.Goal then
		return
	end
	rec.Claimed[id] = true

	local coins, gems = a.Coins or 0, a.Gems or 0
	if coins > 0 then
		DataService.AddCoins(player, coins, true)
	end
	if gems > 0 then
		DataService.AddGems(player, gems)
	end
	local text = `{a.Title} claimed! +{coins} coins`
	if gems > 0 then
		text ..= ` and +{gems} gems`
	end
	notify(player, text)

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and coins > 0 and remotes:FindFirstChild("CoinCollected") then
		remotes.CoinCollected:FireClient(player, coins, root.Position)
	end

	push(player)
	task.spawn(DataService.Save, player)
end

function AchievementService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "AchievementState", "AchievementClaim", "AchievementRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.AchievementClaim.OnServerEvent:Connect(onClaim)
	remotes.AchievementRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	QuestEvents.Event:Connect(onEvent)

	DataService.OnLoaded(function(player)
		announceNew(player, true) -- achievements already earned in earlier sessions: no toast
		push(player)
	end)

	-- House level / rebirth change without an event, so look for them every few seconds
	task.spawn(function()
		while true do
			task.wait(10)
			for _, player in Players:GetPlayers() do
				if announceNew(player) > 0 then
					push(player)
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		announced[player] = nil
		pending[player] = nil
		lastRequest[player] = nil
	end)
end

return AchievementService