--!nonstrict
-- Placement: ghost preview of a furniture item that follows the mouse over your plot.
--   Click (or Place button) = confirm   R = rotate   X = cancel

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Furniture = require(ReplicatedStorage.Shared.Furniture)
local FurnitureMath = require(ReplicatedStorage.Shared.FurnitureMath)
local FurnitureBuilder = require(ReplicatedStorage.Shared.FurnitureBuilder)

local Placement = {}

local player = Players.LocalPlayer
local VALID_COLOR = Color3.fromRGB(90, 220, 110)
local INVALID_COLOR = Color3.fromRGB(230, 80, 80)

local active = nil -- { Id, Def, Rot, X, Z, Plot, Ghost, Highlight, Valid }
local pointer = nil -- Vector2, screen space (GUI inset already applied)
local placeRemote
local ghostFolder
local bar
local statusLabel
local flashToken = 0

local function snap(v: number): number
	return math.round(v * 2) / 2
end

local function findPlot()
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	for _, plot in plots:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot
		end
	end
	return nil
end

local function flash(text: string)
	flashToken += 1
	local mine = flashToken
	statusLabel.Text = text
	bar.Visible = true
	task.delay(2.5, function()
		if flashToken == mine and not active then
			bar.Visible = false
		end
	end)
end

function Placement.Cancel()
	if not active then
		return
	end
	active.Ghost:Destroy()
	active = nil
	bar.Visible = false
end

local function confirm()
	if not active then
		return
	end
	if not active.Valid then
		statusLabel.Text = "Can't place here (red = blocked)"
		return
	end
	placeRemote:FireServer(active.Id, active.X, active.Z, active.Rot)
	Placement.Cancel()
end

local function rotate()
	if active then
		active.Rot = (active.Rot + 1) % 4
	end
end

function Placement.Start(id: string)
	local def = Furniture.Items[id]
	if not def then
		return
	end
	Placement.Cancel()

	local plot = findPlot()
	if not plot or not plot:FindFirstChild("Floor") then
		flash("You don't have a plot yet.")
		return
	end

	-- Hide the shop panel so it doesn't block the view
	local ui = player.PlayerGui:FindFirstChild("HousefullUI")
	local panel = ui and ui:FindFirstChild("ShopPanel")
	if panel then
		panel.Visible = false
	end

	local ghost = FurnitureBuilder.Build(id, true)
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.Adornee = ghost
	highlight.Parent = ghost
	ghost.Parent = ghostFolder

	active = {
		Id = id,
		Def = def,
		Rot = 0,
		X = 0,
		Z = 0,
		Plot = plot,
		Ghost = ghost,
		Highlight = highlight,
		Valid = false,
	}

	if UserInputService.MouseEnabled then
		pointer = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	end

	statusLabel.Text = `Placing {def.Name}:  click = place  |  R = rotate  |  X = cancel`
	bar.Visible = true
end

-- Where on the plot floor is the pointer aiming? (relative to floor center)
local function aimedPosition(floor: BasePart)
	if not pointer then
		return 0, 0
	end
	local camera = workspace.CurrentCamera
	local ray = camera:ScreenPointToRay(pointer.X, pointer.Y)
	if ray.Direction.Y > -1e-4 then
		return nil, nil
	end
	local floorTop = floor.Position.Y + floor.Size.Y / 2
	local t = (floorTop - ray.Origin.Y) / ray.Direction.Y
	local hit = ray.Origin + ray.Direction * t
	return hit.X - floor.Position.X, hit.Z - floor.Position.Z
end

local function step()
	if not active then
		return
	end
	local plot = active.Plot
	local floor = plot:FindFirstChild("Floor")
	if not plot.Parent or not floor then
		Placement.Cancel()
		return
	end

	local relX, relZ = aimedPosition(floor)
	if relX == nil then
		relX, relZ = active.X, active.Z
	end

	local fx, fz = FurnitureMath.Footprint(active.Def, active.Rot)
	local limit = Config.PlotSize / 2 - 0.5
	local x = math.clamp(snap(relX), -limit + fx / 2, limit - fx / 2)
	local z = math.clamp(snap(relZ), -limit + fz / 2, limit - fz / 2)
	active.X, active.Z = x, z

	-- Overlap check against furniture already on the plot
	local valid = true
	local folder = plot:FindFirstChild("Furniture")
	if folder then
		for _, model in folder:GetChildren() do
			local otherDef = Furniture.Items[model:GetAttribute("Id")]
			if otherDef then
				local ofx, ofz = FurnitureMath.Footprint(otherDef, model:GetAttribute("Rot") or 0)
				if FurnitureMath.Overlaps(x, z, fx, fz, model:GetAttribute("X"), model:GetAttribute("Z"), ofx, ofz) then
					valid = false
					break
				end
			end
		end
	end
	active.Valid = valid

	local floorTop = floor.Position.Y + floor.Size.Y / 2
	active.Ghost:PivotTo(
		CFrame.new(floor.Position.X + x, floorTop + 0.1, floor.Position.Z + z)
			* CFrame.Angles(0, active.Rot * math.pi / 2, 0)
	)
	local color = if valid then VALID_COLOR else INVALID_COLOR
	active.Highlight.FillColor = color
	active.Highlight.OutlineColor = color
end

local function makeButton(parent: Instance, text: string, color: Color3, x: number)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = Color3.fromRGB(20, 20, 20)
	button.BackgroundColor3 = color
	button.Position = UDim2.new(0, x, 1, -10)
	button.AnchorPoint = Vector2.new(0, 1)
	button.Size = UDim2.fromOffset(126, 32)
	button.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = button
	return button
end

function Placement.Init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	placeRemote = remotes:WaitForChild("PlaceFurniture")
	local startRemote = remotes:WaitForChild("StartPlacement")

	ghostFolder = Instance.new("Folder")
	ghostFolder.Name = "PlacementGhost"
	ghostFolder.Parent = workspace

	local gui = Instance.new("ScreenGui")
	gui.Name = "PlacementUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	bar = Instance.new("Frame")
	bar.Visible = false
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -24)
	bar.Size = UDim2.fromOffset(420, 92)
	bar.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	bar.BackgroundTransparency = 0.2
	bar.Parent = gui
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 10)
	barCorner.Parent = bar

	statusLabel = Instance.new("TextLabel")
	statusLabel.BackgroundTransparency = 1
	statusLabel.Position = UDim2.fromOffset(10, 6)
	statusLabel.Size = UDim2.new(1, -20, 0, 36)
	statusLabel.Font = Enum.Font.GothamBold
	statusLabel.TextSize = 14
	statusLabel.TextWrapped = true
	statusLabel.TextColor3 = Color3.new(1, 1, 1)
	statusLabel.Text = ""
	statusLabel.Parent = bar

	local rotateButton = makeButton(bar, "Rotate (R)", Color3.fromRGB(120, 180, 255), 10)
	local placeButton = makeButton(bar, "Place", Color3.fromRGB(110, 210, 120), 147)
	local cancelButton = makeButton(bar, "Cancel (X)", Color3.fromRGB(235, 120, 120), 284)
	rotateButton.Activated:Connect(rotate)
	placeButton.Activated:Connect(confirm)
	cancelButton.Activated:Connect(Placement.Cancel)

	startRemote.OnClientEvent:Connect(function(id)
		Placement.Start(id)
	end)

	UserInputService.InputChanged:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			pointer = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not active or processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			pointer = Vector2.new(input.Position.X, input.Position.Y)
			step()
			confirm()
		elseif t == Enum.UserInputType.Touch then
			pointer = Vector2.new(input.Position.X, input.Position.Y) -- touch: move ghost, confirm with the Place button
		elseif input.KeyCode == Enum.KeyCode.R then
			rotate()
		elseif input.KeyCode == Enum.KeyCode.X then
			Placement.Cancel()
		end
	end)

	RunService.RenderStepped:Connect(step)
end

return Placement