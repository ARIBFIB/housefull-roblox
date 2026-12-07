--!nonstrict
-- EquipmentService (change2 / Module 38): inventory + equipment. SERVER decides everything; client only shows.
-- Data: data.Equipment = { Items = { ["i1"] = { Id, Lv, Locked } }, Equipped = { Tool = uid, ... }, Granted = { [itemId] = true }, NextUid }.
-- Sources: player level rewards (Equipment.Items[].Drop, given when the level reward is claimed), Gear shop (coins), nothing random.
-- Effects: coin earnings (DataService.GetMultiplier, added), house income + Income Jar size (IncomeService uses Equipment.Bonus).
-- change3: item level Upgrade (coins + stones), Evolve (next rarity), BuyStone. Stones: data.Materials.Stone, 2 per claimed player level.
-- Replicate: remotes EquipData (state), EquipAction (Equip / Unequip / Lock / Sell / Buy / Upgrade / Evolve / BuyStone), EquipRequest, EquipFX (effects).
-- Forgiving: gear is never lost when coins run out. Selling asks for a confirm on the client; Locked items cannot be sold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Equipment)
local QuestEvents = require(script.Parent.QuestEvents)

local EquipmentService = {}

local DataService
local remotes
local lastAction = {} -- [Player] = os.clock() (spam guard)
local ACTIONS = { Equip = true, Unequip = true, Lock = true, Sell = true, Buy = true, Upgrade = true, Evolve = true, BuyStone = true }

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

-- Keeps data.Equipment in a safe shape (old saves, bad values) and returns it
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Equipment) ~= "table" then
		data.Equipment = {}
	end
	local r = data.Equipment
	if type(r.Items) ~= "table" then
		r.Items = {}
	end
	if type(r.Equipped) ~= "table" then
		r.Equipped = {}
	end
	if type(r.Granted) ~= "table" then
		r.Granted = {}
	end
	r.NextUid = math.max(1, math.floor(tonumber(r.NextUid) or 1))
	r.StonesTo = math.max(0, math.floor(tonumber(r.StonesTo) or 0)) -- highest level whose stones were given
	if type(data.Materials) ~= "table" then
		data.Materials = {}
	end
	local stones = tonumber(data.Materials.Stone) or 0
	if stones ~= stones or stones < 0 then
		stones = 0
	end
	data.Materials.Stone = math.min(Equipment.MaxStones, math.floor(stones))

	for uid, item in r.Items do
		if type(uid) ~= "string" or type(item) ~= "table" or not Equipment.ById[item.Id] then
			r.Items[uid] = nil
		else
			item.Lv = Equipment.ClampLevel(item.Lv)
			item.Locked = item.Locked == true
		end
	end
	for _, slot in Equipment.Slots do
		local uid = r.Equipped[slot]
		if uid ~= nil then
			local item = r.Items[uid]
			if not item or Equipment.ById[item.Id].Slot ~= slot then
				r.Equipped[slot] = nil
			end
		end
	end
	return r, data
end

local function playerLevel(data): number
	local lv = type(data.Level) == "table" and tonumber(data.Level.Lv) or 1
	return math.max(1, math.floor(lv))
end

local function bonuses(data)
	local out = {}
	for _, stat in Equipment.StatOrder do
		out[stat] = Equipment.Bonus(data, stat)
	end
	return out
end

local function push(player: Player)
	local r, data = record(player)
	if not r or not player.Parent then
		return
	end
	local bonus = bonuses(data)
	player:SetAttribute("EqCoin", bonus.CoinMult)
	player:SetAttribute("EqIncome", bonus.IncomeMult)
	player:SetAttribute("EqJar", bonus.JarSize)

	local items, owned = {}, {}
	for uid, item in r.Items do
		table.insert(items, { Uid = uid, Id = item.Id, Lv = item.Lv, Locked = item.Locked })
		owned[item.Id] = true
	end
	table.sort(items, function(a, b)
		return (tonumber(string.sub(a.Uid, 2)) or 0) < (tonumber(string.sub(b.Uid, 2)) or 0)
	end)
	remotes.EquipData:FireClient(player, {
		Items = items,
		Equipped = table.clone(r.Equipped),
		Owned = owned,
		Bonus = bonus,
		Stones = data.Materials.Stone,
	})
end

local function addItem(r, id: string): string
	local uid = "i" .. r.NextUid
	r.NextUid += 1
	r.Items[uid] = { Id = id, Lv = 1, Locked = false }
	return uid
end

local function isEquipped(r, uid: string): boolean
	for _, slot in Equipment.Slots do
		if r.Equipped[slot] == uid then
			return true
		end
	end
	return false
end

-- Gives every level-reward item the player has already claimed (once each, tracked in Granted)
local function grantDue(player: Player)
	local r, data = record(player)
	if not r then
		return
	end
	local claimed = type(data.Level) == "table" and tonumber(data.Level.Claimed) or 0
	local names = {}
	for _, drop in Equipment.DropList do
		if claimed >= drop.Level and not r.Granted[drop.Id] then
			r.Granted[drop.Id] = true
			local def = Equipment.ById[drop.Id]
			local uid = addItem(r, drop.Id)
			if r.Equipped[def.Slot] == nil then
				r.Equipped[def.Slot] = uid -- empty slot: wear it right away
			end
			table.insert(names, def.Name)
		end
	end
	local stones = 0
	for level = r.StonesTo + 1, math.min(claimed, 50) do
		stones += Equipment.StonesForLevel(level)
	end
	if claimed > r.StonesTo then
		r.StonesTo = math.min(claimed, 50)
		data.Materials.Stone = math.min(Equipment.MaxStones, data.Materials.Stone + stones)
	end
	if #names > 0 or stones > 0 then
		local text = #names > 0 and `New gear: {table.concat(names, ", ")}. ` or ""
		if stones > 0 then
			text ..= `+{stones} Enhancement Stones. `
		end
		notify(player, text .. "Open Gear to use them.")
		task.spawn(DataService.Save, player)
	end
	push(player)
end

local function onAction(player: Player, action: any, arg: any)
	if type(action) ~= "string" or not ACTIONS[action] or type(arg) ~= "string" or #arg > 24 then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.15 then
		return
	end
	lastAction[player] = now

	local r, data = record(player)
	if not r then
		return
	end

	if action == "Buy" then
		local def = Equipment.ById[arg]
		if not def or not def.Price then
			return
		end
		for _, item in r.Items do
			if item.Id == arg then
				notify(player, "You already own that item.")
				return
			end
		end
		if playerLevel(data) < (def.ReqLevel or 1) then
			notify(player, `Reach player level {def.ReqLevel} to buy {def.Name}.`)
			return
		end
		if not DataService.TrySpend(player, def.Price) then
			notify(player, "Not enough coins.")
			return
		end
		local uid = addItem(r, arg)
		if r.Equipped[def.Slot] == nil then
			r.Equipped[def.Slot] = uid
		end
		notify(player, `Bought {def.Name}!`)
	elseif action == "BuyStone" then
		local n = tonumber(arg)
		if n ~= 1 and n ~= 5 then
			return
		end
		if data.Materials.Stone + n > Equipment.MaxStones then
			notify(player, "You cannot carry that many stones.")
			return
		end
		if not DataService.TrySpend(player, Equipment.StonePrice * n) then
			notify(player, "Not enough coins.")
			return
		end
		data.Materials.Stone += n
		notify(player, `Bought {n} Enhancement Stone{n > 1 and "s" or ""}.`)
	elseif action == "Unequip" then
		if not table.find(Equipment.Slots, arg) or r.Equipped[arg] == nil then
			return
		end
		r.Equipped[arg] = nil
	else
		local item = string.match(arg, "^i%d+$") and r.Items[arg] or nil
		if not item then
			return
		end
		local def = Equipment.ById[item.Id]
		if action == "Equip" then
			r.Equipped[def.Slot] = arg
			notify(player, `Equipped {def.Name}.`)
		elseif action == "Upgrade" then
			local cost = Equipment.UpgradeCost(def, item.Lv)
			if not cost then
				notify(player, `{def.Name} is already at max level.`)
				return
			end
			if DataService.GetCoins(player) < cost.Coins or data.Materials.Stone < cost.Stones then
				notify(player, `Upgrade needs {cost.Coins} coins and {cost.Stones} stones.`)
				return
			end
			if not DataService.TrySpend(player, cost.Coins) then
				return
			end
			data.Materials.Stone -= cost.Stones
			item.Lv += 1
			notify(player, `{def.Name} is now item level {item.Lv}!`)
			remotes.EquipFX:FireClient(player, "Upgrade", arg, item.Lv)
			QuestEvents.Fire(player, "Upgrade", 1)
		elseif action == "Evolve" then
			local evo = Equipment.Evolutions[item.Id]
			if not evo then
				notify(player, "This item cannot evolve.")
				return
			end
			if item.Lv < evo.ItemLevel then
				notify(player, `Reach item level {evo.ItemLevel} first.`)
				return
			end
			if playerLevel(data) < evo.PlayerLevel then
				notify(player, `Reach player level {evo.PlayerLevel} to evolve this item.`)
				return
			end
			if DataService.GetCoins(player) < evo.Coins or data.Materials.Stone < evo.Stones then
				notify(player, `Evolution needs {evo.Coins} coins and {evo.Stones} stones.`)
				return
			end
			if not DataService.TrySpend(player, evo.Coins) then
				return
			end
			data.Materials.Stone -= evo.Stones
			item.Id = evo.To
			item.Lv = Equipment.EvolveStartLevel
			notify(player, `{def.Name} evolved into {Equipment.ById[evo.To].Name}!`)
			remotes.EquipFX:FireClient(player, "Evolve", arg, item.Lv)
			QuestEvents.Fire(player, "Evolve", 1)
		elseif action == "Lock" then
			item.Locked = not item.Locked
		elseif action == "Sell" then
			if isEquipped(r, arg) then
				notify(player, "Unequip it before selling.")
				return
			end
			if item.Locked then
				notify(player, "That item is locked. Unlock it first.")
				return
			end
			local value = Equipment.SellValue(def)
			r.Items[arg] = nil
			DataService.AddCoins(player, value, true)
			notify(player, `Sold {def.Name} for {value} coins.`)
		end
	end

	push(player)
	task.spawn(DataService.Save, player)
end

function EquipmentService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "EquipData", "EquipAction", "EquipRequest", "EquipFX" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.EquipAction.OnServerEvent:Connect(onAction)
	remotes.EquipRequest.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if lastAction[player] and now - lastAction[player] < 0.15 then
			return
		end
		lastAction[player] = now
		push(player)
	end)

	-- Equipped Tool adds to the coin multiplier (ADD, like pets and levels)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local value = baseMultiplier(player)
		return value + Equipment.Bonus(DataService.GetData(player), "CoinMult")
	end

	DataService.OnLoaded(function(player)
		grantDue(player)
		player:GetAttributeChangedSignal("PlayerClaimed"):Connect(function()
			grantDue(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return EquipmentService
