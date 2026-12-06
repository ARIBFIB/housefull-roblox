--!nonstrict
-- QuestService: 3 daily quests per player, progress tracked on the server, rewards given on claim.
-- The record lives in the normal player data (data.Quests) so it saves with everything else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage.Shared.Quests)
local QuestEvents = require(script.Parent.QuestEvents)

local QuestService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)

local function today(): number
	return math.floor(os.time() / Quests.DayLength)
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local day = today()
	local rec = data.Quests
	if type(rec) ~= "table" or rec.Day ~= day then
		rec = { Day = day, Progress = { 0, 0, 0 }, Claimed = { false, false, false }, Bonus = false }
		data.Quests = rec
	end
	return rec, day
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.5 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function notify(player: Player, text: string)
	if remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function push(player: Player)
	local rec, day = record(player)
	if not rec then
		return
	end
	local out = {}
	for i, quest in Quests.ForDay(day) do
		out[i] = {
			Title = quest.Title,
			Goal = quest.Goal,
			Progress = rec.Progress[i],
			Claimed = rec.Claimed[i],
			Coins = quest.Coins or 0,
			Gems = quest.Gems or 0,
		}
	end
	remotes.QuestState:FireClient(player, {
		Quests = out,
		BonusGems = Quests.AllClaimedGems,
		BonusClaimed = rec.Bonus,
		SecondsLeft = (day + 1) * Quests.DayLength - os.time(),
	})
end

local function onClaim(player: Player, index)
	if typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 3 then
		return
	end
	if tooFast(player) then
		return
	end
	local rec, day = record(player)
	if not rec then
		return
	end
	local quest = Quests.ForDay(day)[index]
	if rec.Claimed[index] or rec.Progress[index] < quest.Goal then
		return
	end
	rec.Claimed[index] = true

	local coins, gems = quest.Coins or 0, quest.Gems or 0
	if coins > 0 then
		DataService.AddCoins(player, coins, true) -- fixed reward, not multiplied
	end
	if gems > 0 then
		DataService.AddGems(player, gems)
	end
	local text = `Quest done! +{coins} coins`
	if gems > 0 then
		text ..= ` and +{gems} gems`
	end
	notify(player, text)

	if not rec.Bonus and rec.Claimed[1] and rec.Claimed[2] and rec.Claimed[3] then
		rec.Bonus = true
		DataService.AddGems(player, Quests.AllClaimedGems)
		notify(player, `All quests done! Bonus +{Quests.AllClaimedGems} gems`)
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and coins > 0 and remotes:FindFirstChild("CoinCollected") then
		remotes.CoinCollected:FireClient(player, coins, root.Position)
	end

	push(player)
	task.spawn(DataService.Save, player)
end

local function onEvent(player: Player, kind: string, amount: number)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return
	end
	local rec, day = record(player)
	if not rec then
		return
	end
	local changed = false
	for i, quest in Quests.ForDay(day) do
		if quest.Kind == kind and not rec.Claimed[i] and rec.Progress[i] < quest.Goal then
			rec.Progress[i] = math.min(quest.Goal, rec.Progress[i] + amount)
			changed = true
		end
	end
	if changed then
		push(player)
	end
end

function QuestService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "QuestState", "QuestClaim", "QuestRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.QuestClaim.OnServerEvent:Connect(onClaim)
	remotes.QuestRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	QuestEvents.Event:Connect(onEvent)
	DataService.OnLoaded(push)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return QuestService