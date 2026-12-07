--!nonstrict
-- DecorService (change32): ghar ki deewar/farsh ka rang kharido aur lagao. Data: data.Decor = { Wall, Floor, Owned = { W1, F1, ... } }.
-- Server paise kaatta hai aur plot ke parts ka rang badalta hai. Player jane par plot default rang par wapas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Decor = require(ReplicatedStorage.Shared.Decor)

local DecorService = {}

local DataService
local PlotService
local remotes
local lastRequest = {} -- [Player] = os.clock()
local appliedPlot = {} -- [Player] = plot Model jis par rang laga hai

local WALL_PARTS = { "BackWall", "LeftWall", "RightWall", "FrontWallLeft", "FrontWallRight", "DoorLintel" }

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

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Decor) ~= "table" then
		data.Decor = {}
	end
	local d = data.Decor
	if type(d.Owned) ~= "table" then
		d.Owned = {}
	end
	d.Owned.W1 = true
	d.Owned.F1 = true
	d.Wall = math.clamp(math.floor(tonumber(d.Wall) or 1), 1, #Decor.Walls)
	d.Floor = math.clamp(math.floor(tonumber(d.Floor) or 1), 1, #Decor.Floors)
	if not d.Owned["W" .. d.Wall] then
		d.Wall = 1
	end
	if not d.Owned["F" .. d.Floor] then
		d.Floor = 1
	end
	return d
end

local function paint(plot: Model, wallIndex: number, floorIndex: number)
	local house = plot:FindFirstChild("House")
	if not house then
		return
	end
	local wall = Decor.Walls[wallIndex] or Decor.Walls[1]
	for _, name in WALL_PARTS do
		local part = house:FindFirstChild(name)
		if part then
			part.Color = wall.Color
		end
	end
	local floor = house:FindFirstChild("InteriorFloor")
	local def = Decor.Floors[floorIndex] or Decor.Floors[1]
	if floor then
		floor.Color = def.Color
		floor.Material = def.Material
	end
end

local function push(player: Player)
	local d = record(player)
	if not d then
		return
	end
	remotes.DecorState:FireClient(player, { Wall = d.Wall, Floor = d.Floor, Owned = table.clone(d.Owned) })
end

local function setup(player: Player)
	local d = record(player)
	if not d then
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
	if plot and player.Parent then
		appliedPlot[player] = plot
		paint(plot, d.Wall, d.Floor)
	end
	push(player)
end

local function onAction(player: Player, kind, index)
	if tooFast(player) then
		return
	end
	if kind == "State" then
		push(player)
		return
	end
	if (kind ~= "Wall" and kind ~= "Floor") or typeof(index) ~= "number" or index % 1 ~= 0 then
		return
	end
	local list = if kind == "Wall" then Decor.Walls else Decor.Floors
	local def = list[index]
	if not def then
		return
	end
	local d = record(player)
	if not d then
		return
	end

	local key = (if kind == "Wall" then "W" else "F") .. index
	if not d.Owned[key] then
		if not DataService.TrySpend(player, def.Cost) then
			notify(player, `Not enough coins for {def.Name} ({def.Cost})`)
			return
		end
		d.Owned[key] = true
		notify(player, `Bought {def.Name}!`)
	end
	d[kind] = index

	local plot = appliedPlot[player] or PlotService.GetPlot(player)
	if plot then
		appliedPlot[player] = plot
		paint(plot, d.Wall, d.Floor)
	end
	push(player)
	task.spawn(DataService.Save, player)
end

function DecorService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "DecorState", "DecorAction" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.DecorAction.OnServerEvent:Connect(onAction)
	DataService.OnLoaded(setup)

	Players.PlayerRemoving:Connect(function(player)
		local plot = appliedPlot[player]
		if plot then
			paint(plot, 1, 1) -- agla player is plot par default rang dekhe
		end
		appliedPlot[player] = nil
		lastRequest[player] = nil
	end)
end

return DecorService