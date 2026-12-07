--!nonstrict
-- WorldActivities (change1, Module R3): daily errands, secret spots, resource nodes, region rewards.
-- Data World.luau me: Errands, Secrets, Nodes, NodeKinds, RegionReward*. Save: data.World.{Errand, Secrets, Regions}.
-- WorldService is module ko Init / Build / Tick / OnTalk / AddState se chalata hai. Sab SERVER par; client sirf dikhata hai.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)
local Regions = require(ReplicatedStorage.Shared.Regions)
local Events = require(ReplicatedStorage.Shared.Events)

local WorldActivities = {}

local api = nil
local nodeReady = {} -- [Player] = { [nodeId] = os.clock() jab node dobara ready hoga }

local function zoneOpen(player: Player, zoneId: string): boolean
	local zone = World.ZoneById[zoneId]
	return zone ~= nil and api.UnlockService.IsUnlocked(player, zone.Unlock)
end

local function npcOpen(player: Player, npcId: string): boolean
	local npc = World.NpcById[npcId]
	return npc ~= nil and zoneOpen(player, npc.Zone)
end

local function ensure(w)
	for _, key in { "Secrets", "Regions", "Gifts" } do
		if type(w[key]) ~= "table" then
			w[key] = {}
		end
	end
end

local function dayNumber(): number
	return math.floor(os.time() / 86400) -- UTC din
end

-- ---------------------------------------------------------------
-- Daily errand
-- ---------------------------------------------------------------
local function pickErrand(player: Player, day: number)
	local list = World.Errands
	local n = #list
	for i = 0, n - 1 do
		local errand = list[((day + i) % n) + 1]
		if npcOpen(player, errand.From) and npcOpen(player, errand.To) then
			return errand
		end
	end
	return nil
end

-- Aaj ka errand record (naya din = naya errand). Returns rec, errand
local function errandRecord(player: Player, w)
	local day = dayNumber()
	local rec = w.Errand
	if type(rec) ~= "table" or rec.Day ~= day then
		local errand = pickErrand(player, day)
		rec = { Day = day, Id = errand and errand.Id or "", Taken = false, Done = false }
		w.Errand = rec
	elseif not World.ErrandById[rec.Id] and not rec.Done then
		-- aaj pehle koi errand khula nahi tha (ya data purana): dobara dekho
		local errand = pickErrand(player, day)
		rec.Id = errand and errand.Id or ""
		rec.Taken = false
	end
	return rec, World.ErrandById[rec.Id]
end

local function errandText(player: Player, w): string
	local rec, errand = errandRecord(player, w)
	if not errand then
		return "Open more areas to get daily errands."
	end
	local from = World.NpcById[errand.From]
	local to = World.NpcById[errand.To]
	if rec.Done then
		return "Done for today! A new errand comes tomorrow."
	elseif rec.Taken then
		return `Take {errand.Item} to {to.Name} ({World.ZoneById[to.Zone].Name}).`
	end
	return `Talk to {from.Name} ({World.ZoneById[from.Zone].Name}) to start. Pays {errand.Coins} coins.`
end

-- NPC se baat: errand shuru / poora. Returns dialogue text ya nil (nil = normal kahani)
function WorldActivities.OnTalk(player: Player, npc, w): string?
	ensure(w)
	-- Daily gift (change4): har NPC se roz pehli baat par chhota tohfa, region Tier x 25 coins
	local today = dayNumber()
	if w.Gifts[npc.Id] ~= today then
		w.Gifts[npc.Id] = today
		local region = Regions.ByZone[npc.Zone]
		local gift = 25 * (region and region.Tier or 1)
		local got = api.DataService.AddCoins(player, gift)
		api.Notify(player, `{npc.Name} gave you a daily gift: +{got} coins`)
		api.Save(player)
	end
	local rec, errand = errandRecord(player, w)
	if not errand or rec.Done then
		return nil
	end
	if rec.Taken and npc.Id == errand.To then
		rec.Done = true
		local got = api.DataService.AddCoins(player, errand.Coins)
		local gems = errand.Gems or 0
		if gems > 0 then
			api.DataService.AddGems(player, gems)
		end
		local extra = gems > 0 and `, +{gems} gem` or ""
		api.Notify(player, `Errand done! +{got} coins{extra}`)
		return "Just what I needed. Thank you! Here is your reward."
	elseif not rec.Taken and npc.Id == errand.From then
		rec.Taken = true
		local to = World.NpcById[errand.To]
		return `New errand! Take {errand.Item} to {to.Name} in {World.ZoneById[to.Zone].Name}.`
	end
	return nil
end

-- ---------------------------------------------------------------
-- Resource nodes
-- ---------------------------------------------------------------
local function onNode(player: Player, node)
	local kind = World.NodeKinds[node.Kind]
	local zone = World.ZoneById[node.Zone]
	if not kind or not zone or not api.UnlockService.IsUnlocked(player, zone.Unlock) then
		return
	end
	if not api.Record(player) then
		return
	end
	local ready = nodeReady[player]
	if not ready then
		ready = {}
		nodeReady[player] = ready
	end
	local now = os.clock()
	local waitLeft = (ready[node.Id] or 0) - now
	if waitLeft > 0 then
		api.Notify(player, `{kind.Name} is recharging: {math.ceil(waitLeft)}s left.`)
		return
	end
	ready[node.Id] = now + kind.Cooldown / Events.NodeCooldownDiv(node.Kind)
	local parts = {}
	if kind.Coins > 0 then
		local got = api.DataService.AddCoins(player, kind.Coins * Events.NodeCoinMult())
		table.insert(parts, `+{got} coins`)
	end
	if kind.Gems > 0 then
		api.DataService.AddGems(player, kind.Gems)
		table.insert(parts, `+{kind.Gems} gem`)
	end
	api.Notify(player, `{kind.Name}: {table.concat(parts, ", ")}`)
	api.Save(player)
end

-- ---------------------------------------------------------------
-- Secrets + region rewards (Tick se, har 0.5 sec)
-- ---------------------------------------------------------------
local function checkSecrets(player: Player, w, pos: Vector3)
	for _, secret in World.Secrets do
		if not w.Secrets[secret.Id] and (secret.Pos - pos).Magnitude <= (secret.Radius or 6) and zoneOpen(player, secret.Zone) then
			w.Secrets[secret.Id] = true
			local coins = secret.Coins or 0
			local gems = secret.Gems or 0
			if coins > 0 then
				api.DataService.AddCoins(player, coins, true)
			end
			if gems > 0 then
				api.DataService.AddGems(player, gems)
			end
			local found = 0
			for id in w.Secrets do
				if World.SecretById[id] then
					found += 1
				end
			end
			local reward = `+{coins} coins`
			if gems > 0 then
				reward ..= `, +{gems} gem`
			end
			api.Notify(player, `Secret found: {secret.Name}! {reward} ({found}/{#World.Secrets})`)
			api.Push(player)
			api.Save(player)
		end
	end
end

local function regionComplete(w, region): boolean
	for _, zoneId in region.Zones do
		if not w.Zones[zoneId] then
			return false
		end
	end
	for _, star in World.Stars do
		if Regions.ByZone[star.Zone] == region and not w.Stars[star.Id] then
			return false
		end
	end
	return true
end

local function checkRegions(player: Player, w)
	for _, region in Regions.List do
		if region.Id ~= "Other" and not w.Regions[region.Id] and regionComplete(w, region) then
			w.Regions[region.Id] = true
			local reward = Regions.RewardOf(region)
			api.DataService.AddCoins(player, reward.Coins, true)
			api.DataService.AddGems(player, reward.Gems)
			api.Notify(player, `{region.Name} complete! All areas visited and stars found: +{reward.Coins} coins, +{reward.Gems} gems`)
			api.Push(player)
			api.Save(player)
		end
	end
end

function WorldActivities.Tick(player: Player, w, pos: Vector3, tick: number)
	ensure(w)
	checkSecrets(player, w, pos)
	if tick % 4 == 0 then
		checkRegions(player, w)
	end
end

-- WorldState me jodo (client Map dikhata hai)
function WorldActivities.AddState(player: Player, w, state)
	ensure(w)
	local secrets = {}
	for id in w.Secrets do
		if World.SecretById[id] then
			secrets[id] = true
		end
	end
	state.Secrets = secrets
	state.TotalSecrets = #World.Secrets
	state.Regions = table.clone(w.Regions)
	state.Errand = errandText(player, w)
end

-- ---------------------------------------------------------------
-- Build
-- ---------------------------------------------------------------
function WorldActivities.Build(world: Instance)
	local kit = api.Kit
	local GY = kit.GY
	local folder = Instance.new("Folder")
	folder.Name = "Activities"
	folder.Parent = world

	for _, node in World.Nodes do
		local kind = World.NodeKinds[node.Kind]
		if kind then
			local part
			if kind.Round then
				part = kit.make(folder, "Node_" .. node.Id, Vector3.new(4, 4, 4), Vector3.new(node.X, GY + 2.2, node.Z), kind.Color, kind.Mat, Enum.PartType.Ball)
			else
				part = kit.make(folder, "Node_" .. node.Id, Vector3.new(3.6, 3.6, 3.6), Vector3.new(node.X, GY + 1.8, node.Z), kind.Color, kind.Mat)
			end
			kit.billboard(part, kind.Name, 4, 170, kind.Color)
			kit.addPrompt(part, kind.Action, kind.Name, function(player)
				onNode(player, node)
			end)
		end
	end

	-- Bus stops: E dabao = World Map
	for _, stop in World.BusStops or {} do
		local pole = kit.make(folder, "BusPole_" .. stop.Id, Vector3.new(0.6, 9, 0.6), Vector3.new(stop.X, GY + 4.5, stop.Z), Color3.fromRGB(60, 62, 72), Enum.Material.Metal)
		local sign = kit.make(folder, "BusSign_" .. stop.Id, Vector3.new(6, 3, 0.5), Vector3.new(stop.X, GY + 8, stop.Z), Color3.fromRGB(40, 150, 230), Enum.Material.SmoothPlastic)
		kit.make(folder, "BusBench_" .. stop.Id, Vector3.new(6, 1, 2), Vector3.new(stop.X, GY + 1, stop.Z + 3), Color3.fromRGB(150, 110, 75), Enum.Material.WoodPlanks)
		kit.billboard(sign, stop.Name, 3, 200, Color3.fromRGB(255, 255, 255))
		kit.addPrompt(pole, "Open Map", stop.Name, kit.openPanelFor("ZoneMarket", "Map"))
	end

	-- Secret spots: halki sparkle (jagah ka ishara)
	for _, secret in World.Secrets do
		local spot = kit.make(folder, "Secret_" .. secret.Id, Vector3.new(0.6, 0.6, 0.6), Vector3.new(secret.Pos.X, GY + 1.2, secret.Pos.Z), Color3.fromRGB(200, 160, 255), Enum.Material.Neon, Enum.PartType.Ball)
		spot.CanCollide = false
		spot.Transparency = 0.5
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Rate = 5
		sparkle.Lifetime = NumberRange.new(1, 2)
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new(0.5)
		sparkle.LightEmission = 1
		sparkle.Color = ColorSequence.new(Color3.fromRGB(220, 190, 255))
		sparkle.Parent = spot
	end
end

function WorldActivities.PlayerLeft(player: Player)
	nodeReady[player] = nil
end

-- api = { DataService, UnlockService, Notify, Save, Push, Record, Kit = { make, billboard, addPrompt, GY } }
function WorldActivities.Init(a)
	api = a
end

return WorldActivities
