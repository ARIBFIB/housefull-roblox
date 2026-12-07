--!nonstrict
-- MissionService (change5): Weekly quests + Story missions. SERVER decides everything; client only shows.
-- Data: data.Missions = { Week, WProgress = {n,n,n}, WClaimed = {b,b,b}, WBonus, Step, SProgress }.
--   Weekly reset hota hai jab UTC hafta badle. Story permanent hai (Step = abhi ka mission, #Story + 1 = sab complete).
-- Progress QuestEvents se aata hai (Coin / Job / Place / Buy / Upgrade / Evolve). Level / House / Rebirth data se padhe jate hain.
-- Remotes: MissionState (server -> client), MissionRequest, MissionClaim("W", index) / ("S"), MissionMilestone (banner).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Shared.Levels)
local Missions = require(ReplicatedStorage.Shared.Missions)
local QuestEvents = require(script.Parent.QuestEvents)

local MissionService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)
local pending = {} -- [Player] = true jab tak push schedule hai

local function num(x): number
	local n = tonumber(x) or 0
	if n ~= n or n == math.huge or n == -math.huge then
		return 0
	end
	return n
end

local function currentWeek(): number
	return math.floor(os.time() / Missions.WeekLength)
end

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

-- Data ko hamesha safe shape me rakhta hai
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Missions) ~= "table" then
		data.Missions = {}
	end
	local rec = data.Missions
	local week = currentWeek()
	if rec.Week ~= week or type(rec.WProgress) ~= "table" or type(rec.WClaimed) ~= "table" then
		rec.Week = week
		rec.WProgress = { 0, 0, 0 }
		rec.WClaimed = { false, false, false }
		rec.WBonus = false
	end
	for i = 1, 3 do
		rec.WProgress[i] = math.max(0, math.floor(num(rec.WProgress[i])))
		rec.WClaimed[i] = rec.WClaimed[i] == true
	end
	rec.WBonus = rec.WBonus == true
	rec.Step = math.clamp(math.floor(num(rec.Step)), 1, #Missions.Story + 1)
	rec.SProgress = math.max(0, math.floor(num(rec.SProgress)))
	return rec, data, week
end

-- Story step ka abhi ka progress (counter ya data se)
local function storyProgress(step, rec, data): number
	local value
	if step.Kind == "Level" then
		value = type(data.Level) == "table" and Levels.Clamp(data.Level.Lv) or 1
	elseif step.Kind == "House" then
		value = math.floor(num(data.HouseLevel))
	elseif step.Kind == "Rebirth" then
		value = math.floor(num(data.Rebirths))
	else
		value = rec.SProgress
	end
	return math.clamp(value, 0, step.Goal)
end

local function push(player: Player)
	local rec, data, week = record(player)
	if not rec then
		return
	end
	local weekly = {}
	local claimable = 0
	for i, quest in Missions.ForWeek(week) do
		weekly[i] = {
			Title = quest.Title,
			Goal = quest.Goal,
			Progress = math.min(quest.Goal, rec.WProgress[i]),
			Claimed = rec.WClaimed[i],
			Coins = quest.Coins or 0,
			Gems = quest.Gems or 0,
		}
		if not rec.WClaimed[i] and rec.WProgress[i] >= quest.Goal then
			claimable += 1
		end
	end

	local story = { Total = #Missions.Story, Step = rec.Step, Done = rec.Step > #Missions.Story }
	local step = Missions.Story[rec.Step]
	if step then
		local progress = storyProgress(step, rec, data)
		story.Title = step.Title
		story.Goal = step.Goal
		story.Progress = progress
		story.Coins = step.Coins or 0
		story.Gems = step.Gems or 0
		local nextStep = Missions.Story[rec.Step + 1]
		story.NextTitle = nextStep and nextStep.Title or nil
		if progress >= step.Goal then
			claimable += 1
		end
	end

	remotes.MissionState:FireClient(player, {
		Weekly = weekly,
		WeeklyBonusGems = Missions.WeeklyBonusGems,
		WeeklyBonusClaimed = rec.WBonus,
		SecondsLeft = (week + 1) * Missions.WeekLength - os.time(),
		Story = story,
		Claimable = claimable,
	})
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

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.5 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function give(player: Player, coins: number, gems: number)
	if coins > 0 then
		DataService.AddCoins(player, coins, true) -- fixed inaam, multiplier nahi lagta
	end
	if gems > 0 then
		DataService.AddGems(player, gems)
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if coins > 0 and root and remotes:FindFirstChild("CoinCollected") then
		remotes.CoinCollected:FireClient(player, coins, root.Position)
	end
end

local function claimWeekly(player: Player, rec, week: number, index)
	if typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 3 then
		return
	end
	local quest = Missions.ForWeek(week)[index]
	if rec.WClaimed[index] or rec.WProgress[index] < quest.Goal then
		return
	end
	rec.WClaimed[index] = true -- pehle mark karo, phir do
	local coins, gems = quest.Coins or 0, quest.Gems or 0
	give(player, coins, gems)
	local text = `Weekly quest done! +{coins} coins`
	if gems > 0 then
		text ..= ` and +{gems} gems`
	end
	notify(player, text)

	if not rec.WBonus and rec.WClaimed[1] and rec.WClaimed[2] and rec.WClaimed[3] then
		rec.WBonus = true
		DataService.AddGems(player, Missions.WeeklyBonusGems)
		notify(player, `All weekly quests done! Bonus +{Missions.WeeklyBonusGems} gems`)
	end
end

local function claimStory(player: Player, rec, data)
	local step = Missions.Story[rec.Step]
	if not step then
		return
	end
	if storyProgress(step, rec, data) < step.Goal then
		return
	end
	local number = rec.Step
	rec.Step += 1 -- pehle aage badhao, phir do (double claim nahi)
	rec.SProgress = 0
	local coins, gems = step.Coins or 0, step.Gems or 0
	give(player, coins, gems)
	remotes.MissionMilestone:FireClient(player, {
		Title = step.Title,
		Coins = coins,
		Gems = gems,
		Step = number,
		Total = #Missions.Story,
	})
end

local function onClaim(player: Player, which, index)
	if which ~= "W" and which ~= "S" then
		return
	end
	if tooFast(player) then
		return
	end
	local rec, data, week = record(player)
	if not rec then
		return
	end
	if which == "W" then
		claimWeekly(player, rec, week, index)
	else
		claimStory(player, rec, data)
	end
	push(player)
	task.spawn(DataService.Save, player) -- turant save, crash par dobara claim na ho
end

local function onEvent(player: Player, kind, amount)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or type(kind) ~= "string" then
		return
	end
	if not Missions.Counters[kind] then
		return
	end
	local n = math.clamp(math.floor(num(amount)), 0, 100)
	if n <= 0 then
		return
	end
	local rec, _, week = record(player)
	if not rec then
		return
	end
	local changed = false
	for i, quest in Missions.ForWeek(week) do
		if quest.Kind == kind and not rec.WClaimed[i] and rec.WProgress[i] < quest.Goal then
			rec.WProgress[i] = math.min(quest.Goal, rec.WProgress[i] + n)
			changed = true
		end
	end
	local step = Missions.Story[rec.Step]
	if step and step.Kind == kind and rec.SProgress < step.Goal then
		rec.SProgress = math.min(step.Goal, rec.SProgress + n)
		changed = true
	end
	if changed then
		schedulePush(player)
	end
end

function MissionService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "MissionState", "MissionRequest", "MissionClaim", "MissionMilestone" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.MissionClaim.OnServerEvent:Connect(onClaim)
	remotes.MissionRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	QuestEvents.Event:Connect(onEvent)

	DataService.OnLoaded(function(player)
		push(player)
		-- Level / House / Rebirth missions: ye badlen to client ko batao
		for _, attribute in { "PlayerLevel", "HouseLevel", "Rebirths" } do
			player:GetAttributeChangedSignal(attribute):Connect(function()
				schedulePush(player)
			end)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		pending[player] = nil
	end)
end

return MissionService
