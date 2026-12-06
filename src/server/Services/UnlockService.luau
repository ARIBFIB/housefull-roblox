--!nonstrict
-- UnlockService (change27): playtime ginta hai, features unlock karta hai.
-- Data: data.Unlock = { Playtime (seconds), Done = { [Id] = true } }. Unlock permanent hai, kabhi wapas lock nahi hota.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Unlocks = require(ReplicatedStorage.Shared.Unlocks)
local Progression = require(ReplicatedStorage.Shared.Progression)

local UnlockService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)
local lastTick = {} -- [Player] = os.clock()

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.4 then
		return true
	end
	lastRequest[player] = now
	return false
end

-- Purana player? (kuch bana chuka hai) to sab kuch pehle se khula
local function isVeteran(data): boolean
	if (tonumber(data.HouseLevel) or 1) > 1 or (tonumber(data.Rebirths) or 0) > 0 then
		return true
	end
	if type(data.Placed) == "table" and next(data.Placed) ~= nil then
		return true
	end
	if type(data.Inventory) == "table" and next(data.Inventory) ~= nil then
		return true
	end
	return false
end

local function setAttributes(player: Player, u)
	for _, def in Unlocks.List do
		player:SetAttribute("Unlocked_" .. def.Id, Unlocks.UnlockAll or u.Done[def.Id] == true)
	end
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local fresh = type(data.Unlock) ~= "table"
	if fresh then
		data.Unlock = {}
	end
	local u = data.Unlock
	local play = tonumber(u.Playtime) or 0
	if play ~= play or play < 0 or play == math.huge then
		play = 0
	end
	u.Playtime = math.min(play, 1000000000)
	if type(u.Done) ~= "table" then
		u.Done = {}
	end
	for id in u.Done do
		if not Unlocks.ById[id] then
			u.Done[id] = nil
		end
	end
	if fresh and isVeteran(data) then
		for _, def in Unlocks.List do
			u.Done[def.Id] = true
		end
	end
	return u, data
end

-- Kisi feature ko ab use kar sakte hain? (Services guard ke liye)
function UnlockService.IsUnlocked(player: Player, id: string): boolean
	if Unlocks.UnlockAll or not Unlocks.ById[id] then
		return true
	end
	local data = DataService.GetData(player)
	local u = data and data.Unlock
	return type(u) == "table" and type(u.Done) == "table" and u.Done[id] == true
end

local function push(player: Player)
	local u, data = record(player)
	if not u then
		return
	end
	remotes.UnlockState:FireClient(player, {
		Playtime = math.floor(u.Playtime),
		House = Progression.ClampLevel(data.HouseLevel),
		Done = table.clone(u.Done),
	})
end

-- Nayi sharten poori huin? Returns kitne naye unlock hue
local function evaluate(player: Player, u, data): number
	local house = Progression.ClampLevel(data.HouseLevel)
	local newly = 0
	for _, def in Unlocks.List do
		if not u.Done[def.Id] and u.Playtime >= def.Minutes * 60 and house >= def.House then
			u.Done[def.Id] = true
			newly += 1
			notify(player, `Unlocked: {def.Name}! {def.Desc}`)
		end
	end
	if newly > 0 then
		setAttributes(player, u)
	end
	return newly
end

function UnlockService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "UnlockState", "UnlockRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.UnlockRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	DataService.OnLoaded(function(player)
		local u, data = record(player)
		if not u then
			return
		end
		lastTick[player] = os.clock()
		evaluate(player, u, data)
		setAttributes(player, u)
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		lastTick[player] = nil
	end)

	-- Har 5 sec: playtime + check; har 10 sec: progress state client ko
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(5)
			tick += 1
			for _, player in Players:GetPlayers() do
				if lastTick[player] then
					local u, data = record(player)
					if u then
						local now = os.clock()
						u.Playtime += math.clamp(now - lastTick[player], 0, 10)
						lastTick[player] = now
						local newly = evaluate(player, u, data)
						if newly > 0 then
							task.spawn(DataService.Save, player)
						end
						if newly > 0 or tick % 2 == 0 then
							push(player)
						end
					end
				end
			end
		end
	end)
end

return UnlockService