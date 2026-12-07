--!nonstrict
-- PetService: hatch eggs, equip one pet, add its bonus to the coin multiplier.
-- Data lives in data.Pets = { Owned = { petId, ... }, Equipped = index or 0 } (saves with player data).
-- The equipped pet id is mirrored to Player attribute "PetId" so every client can draw it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage.Shared.Pets)

local PetService = {}

local DataService
local remotes
local rng = Random.new()
local lastAction = {}

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local rec = data.Pets
	if type(rec) ~= "table" then
		rec = { Owned = {}, Equipped = 0 }
		data.Pets = rec
	end
	if type(rec.Owned) ~= "table" then
		rec.Owned = {}
	end
	if type(rec.Equipped) ~= "number" or rec.Equipped < 0 or rec.Equipped > #rec.Owned then
		rec.Equipped = 0
	end
	return rec
end

local function equippedDef(player: Player)
	local rec = record(player)
	if not rec or rec.Equipped == 0 then
		return nil
	end
	return Pets.Defs[rec.Owned[rec.Equipped]]
end

local function notify(player: Player, text: string)
	if remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.7 then
		return true
	end
	lastAction[player] = now
	return false
end

local function applyAttribute(player: Player)
	local rec = record(player)
	local id = rec and rec.Equipped > 0 and rec.Owned[rec.Equipped] or nil
	player:SetAttribute("PetId", id)
end

local function push(player: Player)
	local rec = record(player)
	if not rec then
		return
	end
	local def = equippedDef(player)
	remotes.PetState:FireClient(player, {
		Owned = rec.Owned,
		Equipped = rec.Equipped,
		Bonus = def and def.Bonus or 0,
		Max = Pets.MaxOwned,
	})
end

local function roll(egg): string
	local pick = rng:NextNumber() * Pets.TotalWeight(egg)
	local running = 0
	for _, entry in egg.Odds do
		running += entry.Weight
		if pick <= running then
			return entry.Id
		end
	end
	return egg.Odds[#egg.Odds].Id
end

local function onHatch(player: Player, eggId)
	if typeof(eggId) ~= "string" or tooFast(player) then
		return
	end
	local egg = Pets.Eggs[eggId]
	local rec = record(player)
	if not egg or not rec then
		return
	end
	if #rec.Owned >= Pets.MaxOwned then
		notify(player, "Your pet collection is full.")
		return
	end
	local paid
	if egg.Currency == "Gems" then
		paid = DataService.TrySpendGems(player, egg.Price)
	else
		paid = DataService.TrySpend(player, egg.Price)
	end
	if not paid then
		notify(player, `Not enough {string.lower(egg.Currency)} for the {egg.Name} ({egg.Price}).`)
		return
	end

	local petId = roll(egg)
	table.insert(rec.Owned, petId)
	if rec.Equipped == 0 then
		rec.Equipped = #rec.Owned -- first pet is equipped automatically
		applyAttribute(player)
	end
	remotes.PetHatched:FireClient(player, petId)
	push(player)
	task.spawn(DataService.Save, player)
end

local function onEquip(player: Player, index)
	if typeof(index) ~= "number" or index % 1 ~= 0 or tooFast(player) then
		return
	end
	local rec = record(player)
	if not rec or index < 1 or index > #rec.Owned then
		return
	end
	rec.Equipped = if rec.Equipped == index then 0 else index
	applyAttribute(player)
	push(player)
end

-- change35: Pet Fusion. Rarity ke sab pets me se Count pets (equipped sab se aakhir me) hata kar agli rarity ka ek pet milta hai.
local function onFuse(player: Player, rarity)
	if typeof(rarity) ~= "string" or tooFast(player) then
		return
	end
	local rule = Pets.Fusion.Rules[rarity]
	local rec = record(player)
	if not rule or not rec then
		return
	end

	local indices = {}
	for i, id in rec.Owned do
		local def = Pets.Defs[id]
		if def and def.Rarity == rarity then
			table.insert(indices, i)
		end
	end
	if #indices < rule.Count then
		notify(player, `You need {rule.Count} {rarity} pets to fuse (you have {#indices}).`)
		return
	end
	local targets = Pets.FusionTargets(rarity)
	if #targets == 0 then
		return
	end

	-- Equipped pet sab se aakhir me use hota hai
	table.sort(indices, function(a, b)
		local ea, eb = a == rec.Equipped, b == rec.Equipped
		if ea ~= eb then
			return not ea
		end
		return a < b
	end)

	if not DataService.TrySpend(player, rule.Fee) then
		notify(player, `Not enough coins to fuse ({rule.Fee}).`)
		return
	end

	local chosen = {}
	for n = 1, rule.Count do
		chosen[indices[n]] = true
	end
	local wasEquipped = chosen[rec.Equipped] == true

	local newOwned = {}
	local newEquipped = 0
	for i, id in rec.Owned do
		if not chosen[i] then
			table.insert(newOwned, id)
			if i == rec.Equipped then
				newEquipped = #newOwned
			end
		end
	end

	local resultId = targets[rng:NextInteger(1, #targets)]
	table.insert(newOwned, resultId)
	if wasEquipped then
		newEquipped = #newOwned -- equipped pet use hua to naya pet equip ho jata hai
	end
	rec.Owned = newOwned
	rec.Equipped = newEquipped

	applyAttribute(player)
	remotes.PetHatched:FireClient(player, resultId)
	push(player)
	notify(player, `Fusion complete: {rule.Count} {rarity} pets became a {Pets.Defs[resultId].Name}!`)
	task.spawn(DataService.Save, player)
end

function PetService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "PetState", "PetHatch", "PetEquip", "PetHatched", "PetRequest", "PetFuse" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	-- Add the pet bonus on top of the existing coin multiplier (passes, boost, rebirths...)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local def = equippedDef(player)
		return baseMultiplier(player) + (def and def.Bonus or 0)
	end

	remotes.PetHatch.OnServerEvent:Connect(onHatch)
	remotes.PetEquip.OnServerEvent:Connect(onEquip)
	remotes.PetFuse.OnServerEvent:Connect(onFuse)
	remotes.PetRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	DataService.OnLoaded(function(player)
		applyAttribute(player)
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return PetService