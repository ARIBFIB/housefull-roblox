--!nonstrict
-- DecorUI (change32): "Decor" button + panel. Deewar aur farsh ke rang kharido/lagao. Server faisla karta hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Decor = require(ReplicatedStorage.Shared.Decor)

local DecorUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(120, 230, 140)
local MUTED = Color3.fromRGB(170, 175, 190)

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.Parent = parent
	return l
end

function DecorUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("DecorState")
	local actionRemote = remotes:WaitForChild("DecorAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullDecor"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Pehla TextButton = menu bar ka toggle
	local toggle = Instance.new("TextButton")
	toggle.Name = "DecorToggle"
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(110, 200, 200)
	toggle.Text = "Decor"
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "DecorPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 420)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "House Decor", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 30)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(30, 30)
	close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 16
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = panel
	corner(close, 8)

	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.Position = UDim2.fromOffset(12, 50)
	scroll.Size = UDim2.new(1, -24, 1, -62)
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel
	local scrollLayout = Instance.new("UIListLayout")
	scrollLayout.Padding = UDim.new(0, 6)
	scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
	scrollLayout.Parent = scroll

	local cells = {}

	local function section(titleText: string, order: number, kind: string, list)
		local heading = label(scroll, titleText, 16, GOLD)
		heading.Size = UDim2.new(1, 0, 0, 24)
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.LayoutOrder = order

		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, 0, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.BackgroundTransparency = 1
		grid.LayoutOrder = order + 1
		grid.Parent = scroll
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(88, 92)
		gl.CellPadding = UDim2.fromOffset(8, 8)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = grid

		for index, def in list do
			local cell = Instance.new("Frame")
			cell.BackgroundTransparency = 1
			cell.LayoutOrder = index
			cell.Parent = grid

			local swatch = Instance.new("TextButton")
			swatch.Size = UDim2.new(1, 0, 0, 56)
			swatch.BackgroundColor3 = def.Color
			swatch.Text = ""
			swatch.AutoButtonColor = true
			swatch.Parent = cell
			corner(swatch, 8)

			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Color = GOLD
			stroke.Thickness = 0
			stroke.Parent = swatch

			local name = label(cell, def.Name, 11, Color3.new(1, 1, 1))
			name.Position = UDim2.fromOffset(0, 58)
			name.Size = UDim2.new(1, 0, 0, 14)

			local status = label(cell, "", 11, MUTED)
			status.Position = UDim2.fromOffset(0, 73)
			status.Size = UDim2.new(1, 0, 0, 14)

			swatch.Activated:Connect(function()
				actionRemote:FireServer(kind, index)
			end)

			table.insert(cells, { Kind = kind, Index = index, Def = def, Stroke = stroke, Status = status })
		end
	end

	section("Wall colors", 1, "Wall", Decor.Walls)
	section("Floors", 3, "Floor", Decor.Floors)

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" then
			return
		end
		local owned = state.Owned or {}
		for _, cell in cells do
			local key = (if cell.Kind == "Wall" then "W" else "F") .. cell.Index
			local selected = state[cell.Kind] == cell.Index
			cell.Stroke.Thickness = if selected then 3 else 0
			if selected then
				cell.Status.Text = "In use"
				cell.Status.TextColor3 = GREEN
			elseif owned[key] then
				cell.Status.Text = "Owned"
				cell.Status.TextColor3 = MUTED
			else
				cell.Status.Text = `{cell.Def.Cost} coins`
				cell.Status.TextColor3 = GOLD
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	actionRemote:FireServer("State")
end

return DecorUI