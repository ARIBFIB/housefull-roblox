--!nonstrict
-- TitlesUI (change33): "Titles" button + panel. Kamaye hue titles chuno; server unlock aur equip decide karta hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Titles = require(ReplicatedStorage.Shared.Titles)

local TitlesUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(120, 230, 140)
local MUTED = Color3.fromRGB(150, 155, 170)
local ROW = Color3.fromRGB(42, 45, 56)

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
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

function TitlesUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("TitleState")
	local actionRemote = remotes:WaitForChild("TitleAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullTitles"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Pehla TextButton = menu bar ka toggle
	local toggle = Instance.new("TextButton")
	toggle.Name = "TitlesToggle"
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(240, 190, 60)
	toggle.Text = "Titles"
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "TitlesPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 440)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Titles", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 30)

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
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local rows = {}
	for index, def in Titles.List do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 52)
		row.BackgroundColor3 = ROW
		row.LayoutOrder = index
		row.Parent = scroll
		corner(row, 8)

		local name = label(row, def.Name, 16, def.Color)
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(0.6, 0, 0, 20)

		local desc = label(row, def.Desc, 12, MUTED, Enum.Font.Gotham)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(0.66, 0, 0, 18)
		desc.TextTruncate = Enum.TextTruncate.AtEnd

		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -10, 0.5, 0)
		button.Size = UDim2.fromOffset(92, 32)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 14
		button.TextColor3 = Color3.fromRGB(20, 20, 20)
		button.Parent = row
		corner(button, 8)

		button.Activated:Connect(function()
			actionRemote:FireServer("Equip", def.Id)
		end)

		rows[def.Id] = { Button = button }
	end

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" then
			return
		end
		local earned = state.Earned or {}
		for id, r in rows do
			if state.Selected == id then
				r.Button.Text = "Equipped"
				r.Button.BackgroundColor3 = GREEN
			elseif earned[id] then
				r.Button.Text = "Equip"
				r.Button.BackgroundColor3 = GOLD
			else
				r.Button.Text = "Locked"
				r.Button.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			actionRemote:FireServer("State")
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	actionRemote:FireServer("State")
end

return TitlesUI