--!nonstrict
-- FurnitureService: buy / place / pick up / move furniture. The server validates everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Furniture = require(ReplicatedStorage.Shared.Furniture)
local FurnitureMath = require(ReplicatedStorage.Shared.FurnitureMath)
local FurnitureBuilder = require(ReplicatedStorage.Shared.FurnitureBuilder)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Events = require(ReplicatedStorage.Shared.Events)
local Skills = require(ReplicatedStorage.Shared.Skills)
local QuestEvents = require(script.Parent.QuestEvents)

local FurnitureService = {}

local DataService
local PlotService

local remotes = {}
local lastAction = {} -- [Player] = os.clock()
local playerPlot = {} -- [Player] = plot Model (set once furniture is restored)
local entryOf = setmetatable({}, { __mode = "k" }) -- [Model] = entry table in data.Placed

local ACTION_COOLDOWN = 0.2

local function snap(v: number): number
	return math.round(v * 2) / 2
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < ACTION_COOLDOWN then
		return true
	end
	lastAction[player] = now
	return false
end

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

local function pushState(player: Player)
	local data = DataService.GetData(player)
	if data then
		remotes.StateUpdate:FireClient(player, { Inventory = data.Inventory })
	end
end

local function furnitureFolder(plot: Model)
	local folder = plot:FindFirstChild("Furniture")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Furniture"
		folder.Parent = plot
	end
	return folder
end

local function clearPlot(plot: Model)
	local folder = plot:FindFirstChild("Furniture")
	if folder then
		for _, child in folder:GetChildren() do
			entryOf[child] = nil
			child:Destroy()
		end
	end
end

-- Returns the furniture id if it was picked up, otherwise nil.
local function pickUp(player: Player, model: Model)
	local plot = PlotService.GetPlot(player)
	local data = DataService.GetData(player)
	if not plot or not data or not model:IsDescendantOf(plot) then
		return nil
	end
	local entry = entryOf[model]
	local index = entry and table.find(data.Placed, entry)
	if not index then
		return nil
	end
	table.remove(data.Placed, index)
	data.Inventory[entry.Id] = (data.Inventory[entry.Id] or 0) + 1
	entryOf[model] = nil
	model:Destroy()
	pushState(player)
	return entry.Id
end

local function addPrompt(root: BasePart, objectText: string, action: string, key: Enum.KeyCode, offset: Vector2, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = key
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.UIOffset = offset
	prompt.Parent = root
	prompt.Triggered:Connect(callback)
end

local function spawnPlaced(player: Player, plot: Model, entry)
	local def = Furniture.Items[entry.Id]
	local floor = plot:FindFirstChild("Floor")
	if not def or not floor then
		return nil
	end
	local model = FurnitureBuilder.Build(entry.Id, false)
	local floorTop = floor.Position.Y + floor.Size.Y / 2
	model:PivotTo(
		CFrame.new(floor.Position.X + entry.X, floorTop + 0.1, floor.Position.Z + entry.Z)
			* CFrame.Angles(0, entry.Rot * math.pi / 2, 0)
	)
	-- The client reads these to check overlaps in its placement preview
	model:SetAttribute("Id", entry.Id)
	model:SetAttribute("X", entry.X)
	model:SetAttribute("Z", entry.Z)
	model:SetAttribute("Rot", entry.Rot)
	model.Parent = furnitureFolder(plot)
	entryOf[model] = entry

	local root = model.PrimaryPart
	addPrompt(root, def.Name, "Pick up", Enum.KeyCode.E, Vector2.new(0, 0), function(who)
		pickUp(who, model)
	end)
	addPrompt(root, def.Name, "Move", Enum.KeyCode.F, Vector2.new(0, -70), function(who)
		local id = pickUp(who, model)
		if id then
			remotes.StartPlacement:FireClient(who, id)
		end
	end)
	return model
end

local function onBuy(player: Player, id)
	if typeof(id) ~= "string" or not Furniture.Items[id] then
		return
	end
	if tooFast(player) then
		return
	end
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local def = Furniture.Items[id]
	-- change32: event items sirf event ke dauran bikte hain (khareede hue hamesha rakhe ja sakte hain)
	if def.Event and not Events.IsActive(def.Event) then
		local ev = Events.List[def.Event]
		notify(player, `You cannot buy {def.Name} right now: it is only sold during {ev and ev.Name or "its event"}.`)
		return
	end
	-- change29: premium items gems se kharide jate hain
	local paid
	if def.GemPrice then
		paid = DataService.TrySpendGems(player, def.GemPrice)
	else
		paid = DataService.TrySpend(player, math.max(1, math.floor(def.Price * (1 - Skills.Bonus(data, "Discount")) + 0.5)))
	end
	if paid then
		data.Inventory[id] = (data.Inventory[id] or 0) + 1
		pushState(player)
		notify(player, `Bought {def.Name}!`)
		QuestEvents.Fire(player, "Buy", 1)
	elseif def.GemPrice then
		notify(player, `Not enough gems for {def.Name} ({def.GemPrice})`)
	else
		notify(player, `Not enough coins for {def.Name} ({def.Price})`)
	end
end

-- change29: faltu (rakhe hue, na lagaye hue) furniture bech kar coins wapas
local function onSell(player: Player, id)
	if typeof(id) ~= "string" or not Furniture.Items[id] then
		return
	end
	if tooFast(player) then
		return
	end
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local def = Furniture.Items[id]
	if def.NoSell or def.GemPrice then
		notify(player, `You cannot sell {def.Name}: premium items stay with you.`)
		return
	end
	if (data.Inventory[id] or 0) < 1 then
		notify(player, `You cannot sell that: no spare {def.Name}. Pick one up first.`)
		return
	end
	data.Inventory[id] -= 1
	local refund = math.floor(def.Price * math.min(Furniture.SellFraction * (1 + Skills.Bonus(data, "SellBonus")), 0.6))
	DataService.AddCoins(player, refund, true) -- raw: multiplier nahi lagta (koi exploit nahi)
	pushState(player)
	notify(player, `Sold {def.Name} for {refund} coins.`)
end

local function onPlace(player: Player, id, x, z, rot)
	-- Type / sanity checks on everything the client sent
	if typeof(id) ~= "string" or not Furniture.Items[id] then
		return
	end
	if typeof(x) ~= "number" or typeof(z) ~= "number" or typeof(rot) ~= "number" then
		return
	end
	if x ~= x or z ~= z or rot ~= rot or math.abs(x) > 1000 or math.abs(z) > 1000 then
		return
	end
	if rot % 1 ~= 0 then
		return
	end
	rot = rot % 4
	x, z = snap(x), snap(z)

	if tooFast(player) then
		return
	end
	local data = DataService.GetData(player)
	local plot = PlotService.GetPlot(player)
	if not data or not plot then
		return
	end
	local def = Furniture.Items[id]

	if (data.Inventory[id] or 0) < 1 then
		notify(player, `You don't have a {def.Name}. Buy one first.`)
		return
	end
	if #data.Placed >= Progression.MaxFurniture(data.HouseLevel) then
		notify(player, `Your house is full ({Progression.MaxFurniture(data.HouseLevel)} items). Upgrade it for more space!`)
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local floor = plot:FindFirstChild("Floor")
	if not root or not floor then
		return
	end

	-- Player must be near their own plot
	local reach = Config.PlotSize / 2 + 15
	if
		math.abs(root.Position.X - floor.Position.X) > reach
		or math.abs(root.Position.Z - floor.Position.Z) > reach
	then
		notify(player, "Stay near your plot while placing furniture.")
		return
	end

	-- Must fit inside the plot
	local fx, fz = FurnitureMath.Footprint(def, rot)
	if not FurnitureMath.InBounds(x, z, fx, fz, Config.PlotSize) then
		notify(player, "That spot is outside your plot.")
		return
	end

	-- Must not overlap other furniture
	for _, other in data.Placed do
		local otherDef = Furniture.Items[other.Id]
		if otherDef then
			local ofx, ofz = FurnitureMath.Footprint(otherDef, other.Rot)
			if FurnitureMath.Overlaps(x, z, fx, fz, other.X, other.Z, ofx, ofz) then
				notify(player, "Something is already there.")
				return
			end
		end
	end

	local entry = { Id = id, X = x, Z = z, Rot = rot }
	data.Inventory[id] -= 1
	table.insert(data.Placed, entry)
	QuestEvents.Fire(player, "Place", 1)
	spawnPlaced(player, plot, entry)
	pushState(player)
end

local function restore(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local plot
	for _ = 1, 50 do
		plot = PlotService.GetPlot(player)
		if plot or not player.Parent then
			break
		end
		task.wait(0.1)
	end
	if not plot then
		pushState(player)
		return
	end
	playerPlot[player] = plot
	clearPlot(plot)
	for _, entry in data.Placed do
		spawnPlaced(player, plot, entry)
	end
	pushState(player)
end

function FurnitureService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
	remotes.Folder = folder
	for _, name in { "BuyFurniture", "PlaceFurniture", "RequestState", "StateUpdate", "Notify", "StartPlacement", "SellFurniture" } do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end

	remotes.BuyFurniture.OnServerEvent:Connect(onBuy)
	remotes.SellFurniture.OnServerEvent:Connect(onSell)
	remotes.PlaceFurniture.OnServerEvent:Connect(onPlace)
	remotes.RequestState.OnServerEvent:Connect(pushState)

	DataService.OnLoaded(restore)

	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
		local plot = playerPlot[player]
		if plot then
			clearPlot(plot)
			playerPlot[player] = nil
		end
	end)
end

return FurnitureService
