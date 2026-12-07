--!nonstrict
-- PlotService: builds plots, assigns one to each player, teleports them there.
-- Plots are axis-aligned; the front (door side) faces +Z, toward the spawn area.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlotService = {}

local plots = {} -- array of plot Models
local ownerPlot = {} -- [Player] = plot Model

local GROUND_Y = 0 -- top of the baseplate
local FLOOR_THICKNESS = 1
local FLOOR_TOP = GROUND_Y + FLOOR_THICKNESS

local WALL = Color3.fromRGB(235, 225, 205)
local ROOF = Color3.fromRGB(150, 60, 50)
local GRASS = Color3.fromRGB(95, 145, 75)
local WOOD = Color3.fromRGB(160, 120, 80)
local SIGN = Color3.fromRGB(70, 50, 35)

local function makePart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildHouse(plot: Model, center: Vector3)
	-- center = point on the floor top, middle of the house footprint
	local W, D, H = 24, 24, 12
	local DOOR_W, DOOR_H = 6, 8
	local house = Instance.new("Model")
	house.Name = "House"
	house.Parent = plot

	makePart(house, "InteriorFloor", Vector3.new(W, 0.2, D), CFrame.new(center + Vector3.new(0, 0.1, 0)), WOOD, Enum.Material.WoodPlanks)

	makePart(house, "BackWall", Vector3.new(W, H, 1), CFrame.new(center + Vector3.new(0, H / 2, -D / 2 + 0.5)), WALL)
	makePart(house, "LeftWall", Vector3.new(1, H, D), CFrame.new(center + Vector3.new(-W / 2 + 0.5, H / 2, 0)), WALL)
	makePart(house, "RightWall", Vector3.new(1, H, D), CFrame.new(center + Vector3.new(W / 2 - 0.5, H / 2, 0)), WALL)

	-- Front wall with a door opening in the middle
	local sideW = (W - DOOR_W) / 2
	local sideX = DOOR_W / 2 + sideW / 2
	local frontZ = D / 2 - 0.5
	makePart(house, "FrontWallLeft", Vector3.new(sideW, H, 1), CFrame.new(center + Vector3.new(-sideX, H / 2, frontZ)), WALL)
	makePart(house, "FrontWallRight", Vector3.new(sideW, H, 1), CFrame.new(center + Vector3.new(sideX, H / 2, frontZ)), WALL)
	makePart(house, "DoorLintel", Vector3.new(DOOR_W, H - DOOR_H, 1), CFrame.new(center + Vector3.new(0, DOOR_H + (H - DOOR_H) / 2, frontZ)), WALL)

	makePart(house, "Roof", Vector3.new(W + 2, 1, D + 2), CFrame.new(center + Vector3.new(0, H + 0.5, 0)), ROOF, Enum.Material.Slate)
end

local function setSign(plot: Model, text: string)
	local sign = plot:FindFirstChild("Sign")
	local label = sign and sign:FindFirstChild("SurfaceGui") and sign.SurfaceGui:FindFirstChild("Label")
	if label then
		label.Text = text
	end
end

local function buildPlot(index: number)
	local cols = Config.PlotColumns
	local step = Config.PlotSize + Config.PlotSpacing
	local col = (index - 1) % cols
	local row = (index - 1) // cols
	local x = Config.PlotsOrigin.X + (col - (cols - 1) / 2) * step
	local z = Config.PlotsOrigin.Z - row * step
	local floorCenter = Vector3.new(x, GROUND_Y + FLOOR_THICKNESS / 2, z)
	local top = Vector3.new(x, FLOOR_TOP, z)

	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("Index", index)
	plot:SetAttribute("OwnerUserId", 0)

	local floor = makePart(plot, "Floor", Vector3.new(Config.PlotSize, FLOOR_THICKNESS, Config.PlotSize), CFrame.new(floorCenter), GRASS, Enum.Material.Grass)
	plot.PrimaryPart = floor

	-- House sits toward the back, leaving a front yard
	buildHouse(plot, top + Vector3.new(0, 0, -8))

	-- Spawn marker in the front yard (invisible)
	local spawn = makePart(plot, "PlotSpawn", Vector3.new(4, 1, 4), CFrame.new(top + Vector3.new(0, 0.5, 14)), Color3.new(1, 1, 1))
	spawn.Transparency = 1
	spawn.CanCollide = false

	-- Sign facing +Z
	local signPos = top + Vector3.new(12, 3, 20)
	local sign = makePart(plot, "Sign", Vector3.new(10, 5, 1), CFrame.new(signPos) * CFrame.Angles(0, math.pi, 0), SIGN, Enum.Material.Wood)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = "Available"
	label.Parent = gui

	return plot
end

local function teleportToPlot(player: Player)
	local plot = ownerPlot[player]
	local character = player.Character
	if not plot or not character then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	local spawn = plot:FindFirstChild("PlotSpawn")
	if root and spawn then
		character:PivotTo(spawn.CFrame * CFrame.new(0, 3, 0))
	end
end

local function assignPlot(player: Player)
	for _, plot in plots do
		if plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			ownerPlot[player] = plot
			setSign(plot, `{player.DisplayName}'s House`)
			return plot
		end
	end
	warn(`[PlotService] No free plot for {player.Name}`)
	return nil
end

local function onPlayerAdded(player: Player)
	if not assignPlot(player) then
		-- change30: plot nahi bacha - bina plot ke game khelna mumkin nahi, isliye saaf message
		player:Kick("This server is full. Please join another server.")
		return
	end
	player.CharacterAdded:Connect(function()
		teleportToPlot(player)
	end)
	if player.Character then
		task.spawn(teleportToPlot, player)
	end
end

local function onPlayerRemoving(player: Player)
	local plot = ownerPlot[player]
	if plot then
		plot:SetAttribute("OwnerUserId", 0)
		setSign(plot, "Available")
		ownerPlot[player] = nil
	end
end

function PlotService.GetPlot(player: Player)
	return ownerPlot[player]
end

function PlotService.Init()
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	folder.Parent = workspace

	for i = 1, Config.PlotCount do
		local plot = buildPlot(i)
		plot.Parent = folder
		table.insert(plots, plot)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return PlotService