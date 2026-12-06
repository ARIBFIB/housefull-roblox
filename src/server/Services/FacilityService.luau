--!nonstrict
-- FacilityService (change26): production buildings.
-- Data: data.Facilities = { [Id] = { Level, Stored, Last } }. Client sirf Id bhejta hai, numbers sab server ke.
-- Offline-safe: Last timestamp se hisaab (max 4h, 50% speed, storage cap se upar nahi).
-- Rules: kuch kabhi cheena nahi jata, rebirth me bhi nahi. Coins negative nahi hote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Facilities = require(ReplicatedStorage.Shared.Facilities)
local Income = require(ReplicatedStorage.Shared.Income)
local Progression = require(ReplicatedStorage.Shared.Progression)
local UnlockService = require(script.Parent.UnlockService)

local FacilityService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)
local lastAuto = {} -- [Player] = os.clock()

local function clampInt(value, lo, hi)
	local n = tonumber(value) or 0
	if n ~= n or n == math.huge or n == -math.huge then
		n = 0
	end
	return math.clamp(math.floor(n), lo, hi)
end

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

local function jarLevel(data): number
	if type(data.Upgrades) ~= "table" then
		return 0
	end
	return clampInt(data.Upgrades.Jar, 0, 5)
end

-- Data ko safe shape me rakhta hai
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Facilities) ~= "table" then
		data.Facilities = {}
	end
	local f = data.Facilities
	for _, def in Facilities.List do
		local r = f[def.Id]
		if type(r) ~= "table" then
			r = {}
			f[def.Id] = r
		end
		r.Level = clampInt(r.Level, 0, #def.Levels)
		local stored = tonumber(r.Stored) or 0
		if stored ~= stored or stored == math.huge or stored < 0 then
			stored = 0
		end
		r.Stored = stored
		r.Last = clampInt(r.Last, 0, 4000000000)
	end
	return f, data
end

-- Last se ab tak ki production storage me daalo (cap tak). offline = ghar se door tha: 50% speed.
local function settle(rec, def, data, now: number, offline: boolean)
	if rec.Level < 1 then
		return
	end
	if rec.Last <= 0 then
		rec.Last = now
		return
	end
	local dt = math.clamp(now - rec.Last, 0, Income.OfflineMaxSeconds)
	if offline then
		dt *= Income.OfflineFraction
	end
	rec.Last = now
	local lv = def.Levels[rec.Level]
	local cap = Facilities.Cap(def.Id, rec.Level, jarLevel(data))
	if rec.Stored < cap then
		rec.Stored = math.min(cap, rec.Stored + lv.Rate * dt)
	end
end

local function settleAll(player: Player, offline: boolean)
	local f, data = record(player)
	if not f then
		return nil
	end
	local now = os.time()
	for _, def in Facilities.List do
		settle(f[def.Id], def, data, now, offline)
	end
	return f, data
end

local function push(player: Player)
	local f, data = settleAll(player, false)
	if not f then
		return
	end
	local house = Progression.ClampLevel(data.HouseLevel)
	local list = {}
	for _, def in Facilities.List do
		local r = f[def.Id]
		local nextLv = def.Levels[r.Level + 1]
		table.insert(list, {
			Id = def.Id,
			Level = r.Level,
			Stored = math.floor(r.Stored),
			Cap = math.floor(Facilities.Cap(def.Id, r.Level, jarLevel(data))),
			Rate = r.Level > 0 and def.Levels[r.Level].Rate or 0,
			NextCost = nextLv and nextLv.Cost or nil,
			Locked = r.Level == 0 and house < def.UnlockHouse,
		})
	end
	remotes.FacilityState:FireClient(player, { List = list, House = house, ServerTime = os.time() })
end

local function save(player: Player)
	task.spawn(DataService.Save, player) -- turant save
end

-- Sab facilities ka stored coins wallet me. Returns coins gained (multiplier ke baad).
local function collectAll(player: Player, silent: boolean): number
	local f = settleAll(player, false)
	if not f then
		return 0
	end
	local total = 0
	for _, def in Facilities.List do
		local r = f[def.Id]
		local amount = math.floor(r.Stored)
		if amount >= 1 then
			r.Stored -= amount
			total += amount
		end
	end
	if total < 1 then
		if not silent then
			notify(player, "Nothing to collect yet. Your facilities are still working.")
		end
		return 0
	end
	local gained = DataService.AddCoins(player, total)
	if not silent then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and remotes:FindFirstChild("CoinCollected") then
			remotes.CoinCollected:FireClient(player, gained, root.Position)
		end
		notify(player, `Collected +{gained} coins from your facilities.`)
		save(player)
	end
	return gained
end

local function upgrade(player: Player, id)
	local def = type(id) == "string" and Facilities.ById[id] or nil
	if not def then
		return
	end
	local f, data = settleAll(player, false)
	if not f then
		return
	end
	local r = f[id]
	if r.Level >= #def.Levels then
		notify(player, `{def.Name} is already at the max level!`)
		return
	end
	local house = Progression.ClampLevel(data.HouseLevel)
	if r.Level == 0 and house < def.UnlockHouse then
		notify(player, `Needs a {Progression.LevelDef(def.UnlockHouse).Name} first.`)
		return
	end
	local nextLv = def.Levels[r.Level + 1]
	if not DataService.TrySpend(player, nextLv.Cost) then
		local missing = nextLv.Cost - DataService.GetCoins(player)
		notify(player, `You need {missing} more coins for {nextLv.Name}.`)
		return
	end
	-- settle upar ho chuka: purani rate ka hisaab pura, ab naya level
	r.Level += 1
	r.Last = os.time()
	notify(player, `{def.Name} upgraded to {nextLv.Name}!`)
	save(player)
end

local function onAction(player: Player, action, arg)
	if type(action) ~= "string" or tooFast(player) then
		return
	end
	if not UnlockService.IsUnlocked(player, "Facilities") then
		notify(player, "Facilities can't be used yet. Keep playing to unlock it!")
		return
	end
	if action == "Upgrade" then
		upgrade(player, arg)
	elseif action == "Collect" then
		collectAll(player, false)
	end
	push(player)
end

function FacilityService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "FacilityState", "FacilityRequest", "FacilityAction" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.FacilityAction.OnServerEvent:Connect(onAction)
	remotes.FacilityRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	DataService.OnLoaded(function(player)
		settleAll(player, true) -- offline kamai
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		lastAuto[player] = nil
	end)

	-- Har 2 sec: production + auto-collect (pass); har 4 sec: client ko state
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(2)
			tick += 1
			for _, player in Players:GetPlayers() do
				if DataService.GetData(player) then
					settleAll(player, false)
					if player:GetAttribute("Owns_AutoCollect") then
						local now = os.clock()
						if now - (lastAuto[player] or 0) >= Income.AutoCollectEvery then
							lastAuto[player] = now
							collectAll(player, true)
						end
					end
					if tick % 2 == 0 then
						push(player)
					end
				end
			end
		end
	end)
end

return FacilityService