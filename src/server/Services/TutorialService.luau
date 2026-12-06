--!nonstrict
-- TutorialService: walks new players through the first loop (collect, buy, place, job).
-- Progress comes from QuestEvents (server side), the client only shows it. Stored in data.Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local QuestEvents = require(script.Parent.QuestEvents)

local TutorialService = {}

local DataService
local remotes
local lastRequest = {}

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local rec = data.Tutorial
	if type(rec) ~= "table" then
		-- Veterans (already decorated / upgraded) skip the tutorial
		local veteran = #(data.Placed or {}) > 0 or (data.HouseLevel or 1) > 1 or (data.Rebirths or 0) > 0
		rec = { Step = 1, Progress = 0, Done = veteran }
		data.Tutorial = rec
	end
	return rec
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

local function push(player: Player)
	local rec = record(player)
	if not rec then
		return
	end
	local step = Tutorial.Steps[rec.Step]
	remotes.TutorialState:FireClient(player, {
		Done = rec.Done or step == nil,
		Step = rec.Step,
		Total = #Tutorial.Steps,
		Progress = rec.Progress,
		Goal = step and step.Goal or 1,
		Text = step and step.Text or "",
	})
end

local function finish(player: Player, rec, rewarded: boolean)
	rec.Done = true
	if rewarded then
		DataService.AddCoins(player, Tutorial.RewardCoins, true)
		DataService.AddGems(player, Tutorial.RewardGems)
		notify(player, `Tutorial complete! +{Tutorial.RewardCoins} coins and +{Tutorial.RewardGems} gems. Have fun!`)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and remotes:FindFirstChild("CoinCollected") then
			remotes.CoinCollected:FireClient(player, Tutorial.RewardCoins, root.Position)
		end
	end
	push(player)
	task.spawn(DataService.Save, player)
end

local function onEvent(player: Player, kind: string, amount: number)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return
	end
	local rec = record(player)
	if not rec or rec.Done then
		return
	end
	local step = Tutorial.Steps[rec.Step]
	if not step then
		finish(player, rec, false)
		return
	end
	if step.Kind ~= kind then
		return
	end
	rec.Progress = math.min(step.Goal, rec.Progress + amount)
	if rec.Progress >= step.Goal then
		rec.Step += 1
		rec.Progress = 0
		if Tutorial.Steps[rec.Step] then
			notify(player, `Nice! Next: {Tutorial.Steps[rec.Step].Text}`)
		else
			finish(player, rec, true)
			return
		end
	end
	push(player)
end

function TutorialService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "TutorialState", "TutorialSkip", "TutorialRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.TutorialSkip.OnServerEvent:Connect(function(player)
		if tooFast(player) then
			return
		end
		local rec = record(player)
		if rec and not rec.Done then
			finish(player, rec, false) -- skipping gives no reward
		end
	end)
	remotes.TutorialRequest.OnServerEvent:Connect(function(player)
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

return TutorialService