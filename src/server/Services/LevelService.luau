--!nonstrict
-- LevelService (change37): Player Level + XP. Data: data.Level = { Lv, XP, Claimed } (Claimed = sab se bada claim kiya hua level).
-- XP QuestEvents se aata hai (Job / Buy / Place / Coin). Level-up par inaam "Claim" se milta hai (ek baar, server check karta hai).
-- Level ka asli faida: coin multiplier me +0.5% har level (DataService.GetMultiplier me ADD hota hai).
-- Replicate: Player attributes PlayerLevel / PlayerXP / PlayerClaimed (client UI inhi se chalti hai).
-- Level rebirth par reset nahi hota. Purane players ko house level + rebirth ke hisaab se shuruati level milta hai (backpay nahi).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Shared.Levels)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Skills = require(ReplicatedStorage.Shared.Skills)
local QuestEvents = require(script.Parent.QuestEvents)

local LevelService = {}

local DataService
local remotes
local lastClaim = {} -- [Player] = os.clock() (spam guard)

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

-- Purane player (kuch bana chuka hai) ko shuruati level
local function startingLevel(data): number
	local house = math.clamp(math.floor(tonumber(data.HouseLevel) or 1), 1, #Progression.Levels)
	local rebirths = math.max(0, math.floor(tonumber(data.Rebirths) or 0))
	local placed = type(data.Placed) == "table" and next(data.Placed) ~= nil
	local owned = type(data.Inventory) == "table" and next(data.Inventory) ~= nil
	if house > 1 or rebirths > 0 or placed or owned then
		return math.clamp(1 + (house - 1) * 3 + rebirths * 5 + (placed and 1 or 0), 1, 25)
	end
	return 1
end

-- Data ko hamesha safe shape me rakhta hai
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local fresh = type(data.Level) ~= "table"
	if fresh then
		data.Level = {}
	end
	local r = data.Level
	if fresh then
		r.Lv = startingLevel(data)
		r.XP = 0
		r.Claimed = r.Lv -- purane players ko backpay nahi
	end
	r.Lv = Levels.Clamp(r.Lv)
	local xp = tonumber(r.XP) or 0
	if xp ~= xp or xp < 0 or xp == math.huge then
		xp = 0
	end
	r.XP = math.floor(xp)
	r.Claimed = math.clamp(math.floor(tonumber(r.Claimed) or 1), 1, r.Lv)
	if r.Lv >= Levels.MaxLevel then
		r.XP = 0
	end
	return r, data
end

local function setAttributes(player: Player, r)
	player:SetAttribute("PlayerLevel", r.Lv)
	player:SetAttribute("PlayerXP", r.XP)
	player:SetAttribute("PlayerClaimed", r.Claimed)
end

function LevelService.GetLevel(player: Player): number
	local data = DataService.GetData(player)
	local r = data and data.Level
	return type(r) == "table" and Levels.Clamp(r.Lv) or 1
end

local function addXp(player: Player, amount: number)
	local r = record(player)
	if not r or r.Lv >= Levels.MaxLevel or amount <= 0 then
		return
	end
	r.XP += amount
	local gained = 0
	while r.Lv < Levels.MaxLevel do
		local need = Levels.XpFor(r.Lv)
		if r.XP < need then
			break
		end
		r.XP -= need
		r.Lv += 1
		gained += 1
	end
	if r.Lv >= Levels.MaxLevel then
		r.XP = 0
	end
	setAttributes(player, r)

	if gained > 0 then
		remotes.LevelUp:FireClient(player, r.Lv, gained)
		notify(player, `Level up! You are now level {r.Lv}. Coin bonus +{math.floor(Levels.CoinBonus(r.Lv) * 1000 + 0.5) / 10}%`)
		task.spawn(DataService.Save, player)
	end
end

-- Jama hue sab level inaam ek saath
local function claim(player: Player)
	local r = record(player)
	if not r then
		return
	end
	if r.Claimed >= r.Lv then
		notify(player, "No level rewards waiting. Keep playing to level up!")
		return
	end
	local coins, gems, count = 0, 0, 0
	for level = r.Claimed + 1, r.Lv do
		local reward = Levels.Reward(level)
		coins += reward.Coins
		gems += reward.Gems
		count += 1
	end
	r.Claimed = r.Lv -- pehle mark karo, phir do (double claim nahi)
	setAttributes(player, r)

	if coins > 0 then
		DataService.AddCoins(player, coins, true) -- raw: multiplier nahi lagta
	end
	if gems > 0 then
		DataService.AddGems(player, gems)
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if coins > 0 and root and remotes:FindFirstChild("CoinCollected") then
		remotes.CoinCollected:FireClient(player, coins, root.Position)
	end
	local text = `Level rewards claimed ({count}): +{coins} coins`
	if gems > 0 then
		text ..= ` and +{gems} gems`
	end
	notify(player, text)
	task.spawn(DataService.Save, player) -- turant save, crash par dobara claim na ho
end

function LevelService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "LevelUp", "LevelClaim" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.LevelClaim.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if lastClaim[player] and now - lastClaim[player] < 0.5 then
			return
		end
		lastClaim[player] = now
		claim(player)
	end)

	-- Level ka coin bonus: multiplier me ADD (x1 + passes + boost + pet + upgrade + level)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local value = baseMultiplier(player)
		local data = DataService.GetData(player)
		local r = data and data.Level
		if type(r) == "table" then
			value += Levels.CoinBonus(r.Lv)
		end
		return value
	end

	QuestEvents.Event:Connect(function(player, kind, amount)
		if type(kind) ~= "string" then
			return
		end
		local per = Levels.XP[kind]
		if not per then
			return
		end
		local n = math.clamp(math.floor(tonumber(amount) or 1), 0, 100)
		if n > 0 then
			addXp(player, math.floor(per * n * (1 + Skills.Bonus(DataService.GetData(player), "XPMult")) + 0.5))
		end
	end)

	DataService.OnLoaded(function(player)
		local r = record(player)
		if r then
			setAttributes(player, r)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastClaim[player] = nil
	end)
end

return LevelService
