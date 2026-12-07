--!nonstrict
-- SkillService (change4): Skill Tree. Data: data.Skills = { Ranks = { [skillId] = rank }, Respecs = n }.
-- Points: Skills.PointsFor(player level) - Skills.Spent(ranks). Server hi buy / respec decide karta hai.
-- Replicate: Remotes SkillState (server -> client), SkillRequest / SkillBuy / SkillRespec (client -> server).
-- Collector CoinMult yahan DataService.GetMultiplier me ADD hota hai. Baaki stats (XPMult, IncomeMult, JarSize,
-- SellBonus, Discount) ko LevelService, IncomeService aur FurnitureService Skills.Bonus se padhte hain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Shared.Levels)
local Skills = require(ReplicatedStorage.Shared.Skills)

local SkillService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function playerLevel(data): number
	local r = data.Level
	return type(r) == "table" and Levels.Clamp(r.Lv) or 1
end

local function clearRanks(s)
	s.Ranks = {}
	for _, def in Skills.List do
		s.Ranks[def.Id] = 0
	end
end

-- Data ko hamesha safe shape me rakhta hai
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Skills) ~= "table" then
		data.Skills = {}
	end
	local s = data.Skills
	if type(s.Ranks) ~= "table" then
		clearRanks(s)
	end
	for _, def in Skills.List do
		local n = tonumber(s.Ranks[def.Id]) or 0
		if n ~= n then
			n = 0
		end
		s.Ranks[def.Id] = math.clamp(math.floor(n), 0, def.Max)
	end
	local respecs = tonumber(s.Respecs) or 0
	if respecs ~= respecs then
		respecs = 0
	end
	s.Respecs = math.max(0, math.floor(respecs))
	-- Kharch hue points level se zyada nahi ho sakte (corrupt data): reset, points wapas
	if Skills.Spent(s.Ranks) > Skills.PointsFor(playerLevel(data)) then
		clearRanks(s)
	end
	return s, data
end

local function pointsLeft(s, data): number
	return Skills.PointsFor(playerLevel(data)) - Skills.Spent(s.Ranks)
end

local function push(player: Player)
	local s, data = record(player)
	if not s then
		return
	end
	local points = pointsLeft(s, data)
	player:SetAttribute("SkillPoints", points)
	remotes.SkillState:FireClient(player, {
		Ranks = table.clone(s.Ranks),
		Points = points,
		Level = playerLevel(data),
		Respecs = s.Respecs,
	})
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.4 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function buy(player: Player, id)
	if typeof(id) ~= "string" then
		return
	end
	local def = Skills.ById[id]
	if not def or tooFast(player) then
		return
	end
	local s, data = record(player)
	if not s then
		return
	end
	local rank = s.Ranks[id]
	if rank >= def.Max then
		notify(player, `{def.Name} is already at max rank.`)
		return
	end
	local cost = Skills.RankCost(rank + 1)
	if pointsLeft(s, data) < cost then
		notify(player, `Not enough skill points for {def.Name} (need {cost}).`)
		return
	end
	s.Ranks[id] = rank + 1 -- pehle likho, phir push
	push(player)
	notify(player, `{def.Name} rank {rank + 1}: {Skills.Text(def, rank + 1)}`)
	task.spawn(DataService.Save, player)
end

local function respec(player: Player)
	if tooFast(player) then
		return
	end
	local s = record(player)
	if not s then
		return
	end
	if Skills.Spent(s.Ranks) == 0 then
		notify(player, "You have no skills to reset.")
		return
	end
	if s.Respecs >= 1 then
		if not DataService.TrySpendGems(player, Skills.RespecGems) then
			notify(player, `Resetting skills costs {Skills.RespecGems} gems.`)
			return
		end
	end
	clearRanks(s)
	s.Respecs += 1
	push(player)
	notify(player, "Skills reset. All your points are back.")
	task.spawn(DataService.Save, player)
end

function SkillService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "SkillState", "SkillRequest", "SkillBuy", "SkillRespec" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.SkillRequest.OnServerEvent:Connect(function(player)
		push(player)
	end)
	remotes.SkillBuy.OnServerEvent:Connect(buy)
	remotes.SkillRespec.OnServerEvent:Connect(respec)

	-- Collector: coin multiplier me ADD (x1 + passes + boost + pet + upgrade + level + skill)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local value = baseMultiplier(player)
		local data = DataService.GetData(player)
		if data then
			value += Skills.Bonus(data, "CoinMult")
		end
		return value
	end

	DataService.OnLoaded(function(player)
		push(player)
		-- Level badhne par naye points client tak pahunchao
		player:GetAttributeChangedSignal("PlayerLevel"):Connect(function()
			push(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return SkillService
