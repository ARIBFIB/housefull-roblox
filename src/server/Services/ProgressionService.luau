--!nonstrict
-- ProgressionService: house upgrades and Rebirth. The client only asks; the server checks and applies.
-- Remote: ReplicatedStorage.Remotes.ProgressAction ("Upgrade" | "Rebirth").
-- Replicates HouseLevel and Rebirths to the client through player attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)

local ProgressionService = {}

local DataService
local PlotService
local remotes = {}
local lastAction = {} -- [Player] = os.clock()
local plotOf = {} -- [Player] = plot Model (remembered so we can reset it when the player leaves)

local ACTION_COOLDOWN = 0.5
local DEFAULT_ROOF_COLOR = Color3.fromRGB(150, 60, 50)

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

local function refreshAttributes(player: Player, data)
	player:SetAttribute("HouseLevel", Progression.ClampLevel(data.HouseLevel))
	player:SetAttribute("Rebirths", data.Rebirths or 0)
end

local function signLabel(plot: Model)
	local sign = plot:FindFirstChild("Sign")
	local gui = sign and sign:FindFirstChild("SurfaceGui")
	return gui and gui:FindFirstChild("Label")
end

-- Roof color / material and the sign text follow the house level.
local function applyVisuals(player: Player, data)
	local plot = plotOf[player]
	if not plot then
		return
	end
	local level = Progression.ClampLevel(data.HouseLevel)
	local def = Progression.LevelDef(level)
	local house = plot:FindFirstChild("House")
	local roof = house and house:FindFirstChild("Roof")
	if roof then
		roof.Color = def.RoofColor
		roof.Material = def.RoofMaterial
	end
	local label = signLabel(plot)
	if label then
		label.Text = `{player.DisplayName}'s House - Lv {level}`
	end
end

local function upgradeHouse(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local level = Progression.ClampLevel(data.HouseLevel)
	local nextDef = Progression.Levels[level + 1]
	if not nextDef then
		notify(player, "Your house is already fully upgraded!")
		return
	end
	if not DataService.TrySpend(player, nextDef.Cost) then
		notify(player, `You need {nextDef.Cost} coins for the {nextDef.Name}.`)
		return
	end
	data.HouseLevel = level + 1
	refreshAttributes(player, data)
	applyVisuals(player, data)
	notify(player, `House upgraded: {nextDef.Name}!`)
end

local function rebirth(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local level = Progression.ClampLevel(data.HouseLevel)
	if level < #Progression.Levels then
		notify(player, `Upgrade your house to the {Progression.Levels[#Progression.Levels].Name} first.`)
		return
	end
	local rebirths = data.Rebirths or 0
	local cost = Progression.RebirthCost(rebirths)
	if DataService.GetCoins(player) < cost then
		notify(player, `You need {cost} coins to move to a new neighborhood.`)
		return
	end

	-- Reset progress, keep gems, passes, boosts and receipts
	DataService.TrySpend(player, DataService.GetCoins(player))
	if Config.StartingCoins > 0 then
		DataService.AddCoins(player, Config.StartingCoins, true)
	end
	data.Inventory = {}
	data.Placed = {}
	data.JarCoins = 0
	data.HouseLevel = 1
	data.Rebirths = rebirths + 1

	local plot = plotOf[player]
	local furniture = plot and plot:FindFirstChild("Furniture")
	if furniture then
		furniture:ClearAllChildren()
	end

	DataService.AddGems(player, Progression.Rebirth.GemsPerRebirth)
	refreshAttributes(player, data)
	applyVisuals(player, data)
	remotes.StateUpdate:FireClient(player, { Inventory = data.Inventory })

	local bonusPercent = math.floor(Progression.RebirthBonus(data.Rebirths) * 100)
	notify(player, `Welcome to {Progression.NeighborhoodName(data.Rebirths)}! Permanent coin bonus: +{bonusPercent}%`)
	task.spawn(DataService.Save, player)
end

local function onAction(player: Player, action)
	if typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < ACTION_COOLDOWN then
		return
	end
	lastAction[player] = now

	if action == "Upgrade" then
		upgradeHouse(player)
	elseif action == "Rebirth" then
		rebirth(player)
	end
end

local function setupPlayer(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	refreshAttributes(player, data)

	local plot
	for _ = 1, 50 do
		plot = PlotService.GetPlot(player)
		if plot or not player.Parent then
			break
		end
		task.wait(0.1)
	end
	if not plot or not player.Parent then
		return
	end
	plotOf[player] = plot
	applyVisuals(player, data)
end

function ProgressionService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService

	local folder = ReplicatedStorage:WaitForChild("Remotes")
	remotes.Notify = folder:WaitForChild("Notify")
	remotes.StateUpdate = folder:WaitForChild("StateUpdate")
	local action = Instance.new("RemoteEvent")
	action.Name = "ProgressAction"
	action.Parent = folder
	action.OnServerEvent:Connect(onAction)

	DataService.OnLoaded(setupPlayer)

	Players.PlayerRemoving:Connect(function(player)
		local plot = plotOf[player]
		if plot then
			local house = plot:FindFirstChild("House")
			local roof = house and house:FindFirstChild("Roof")
			if roof then
				roof.Color = DEFAULT_ROOF_COLOR
				roof.Material = Enum.Material.Slate
			end
		end
		plotOf[player] = nil
		lastAction[player] = nil
	end)
end

return ProgressionService
