--!nonstrict
-- ShopUI: shop button + panel with Buy / Place for every furniture item.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Furniture = require(ReplicatedStorage.Shared.Furniture)
local Income = require(ReplicatedStorage.Shared.Income)

local ShopUI = {}

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function makeLabel(parent: Instance, text: string, size: number, color: Color3, bold: boolean?)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function makeButton(parent: Instance, text: string, color: Color3)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = Color3.fromRGB(20, 20, 20)
	button.BackgroundColor3 = color
	button.AutoButtonColor = true
	button.Parent = parent
	corner(button, 6)
	return button
end

function ShopUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local buyRemote = remotes:WaitForChild("BuyFurniture")
	local sellRemote = remotes:WaitForChild("SellFurniture")
	local placeRemote = remotes:WaitForChild("PlaceFurniture")
	local stateRemote = remotes:WaitForChild("StateUpdate")
	local requestState = remotes:WaitForChild("RequestState")
	local notifyRemote = remotes:WaitForChild("Notify")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Toggle button
	local toggle = makeButton(gui, "Shop (B)", Color3.fromRGB(255, 190, 50))
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 16, 1, -16)
	toggle.Size = UDim2.fromOffset(130, 44)
	toggle.TextSize = 18

	-- Panel
	local panel = Instance.new("Frame")
	panel.Name = "ShopPanel"
	panel.Visible = false
	panel.AnchorPoint = Vector2.new(0, 1)
	panel.Position = UDim2.new(0, 16, 1, -68)
	panel.Size = UDim2.fromOffset(480, 430)
	panel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	panel.Parent = gui
	corner(panel, 12)

	local title = makeLabel(panel, "Furniture Shop", 20, Color3.new(1, 1, 1), true)
	title.Position = UDim2.fromOffset(12, 8)
	title.Size = UDim2.new(0.5, 0, 0, 30)

	local coinsLabel = makeLabel(panel, "Coins: 0", 18, Color3.fromRGB(255, 210, 80), true)
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -12, 0, 8)
	coinsLabel.Size = UDim2.new(0.45, 0, 0, 30)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(8, 46)
	list.Size = UDim2.new(1, -16, 1, -80)
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list

	local hint = makeLabel(panel, "Place: aim at your plot, click to confirm. R rotates. E pick up, F move. Sell gives 50% back. Purple = limited event item.", 12, Color3.fromRGB(170, 175, 190))
	hint.AnchorPoint = Vector2.new(0, 1)
	hint.Position = UDim2.new(0, 12, 1, -6)
	hint.Size = UDim2.new(1, -24, 0, 28)
	hint.TextWrapped = true

	-- Item rows
	local ownedLabels = {}
	for _, id in Furniture.Order do
		local def = Furniture.Items[id]

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 56)
		row.BackgroundColor3 = if def.Event then Color3.fromRGB(62, 42, 86) elseif def.GemPrice then Color3.fromRGB(36, 52, 74) else Color3.fromRGB(42, 45, 56)
		row.Parent = list
		corner(row, 8)

		local priceText = if def.GemPrice then `{def.GemPrice} gems` else `{def.Price} coins`
		local name = makeLabel(row, `{def.Name}  -  {priceText}`, 15, if def.GemPrice then Color3.fromRGB(120, 220, 255) else Color3.new(1, 1, 1), true)
		name.Position = UDim2.fromOffset(10, 6)
		name.Size = UDim2.new(0.46, 0, 0, 22)
		name.TextTruncate = Enum.TextTruncate.AtEnd

		local owned = makeLabel(row, "Owned: 0", 13, Color3.fromRGB(170, 175, 190))
		owned.Position = UDim2.fromOffset(10, 30)
		owned.Size = UDim2.new(0.46, 0, 0, 18)
		ownedLabels[id] = owned

		local buy = makeButton(row, "Buy", Color3.fromRGB(110, 210, 120))
		buy.AnchorPoint = Vector2.new(0, 0.5)
		buy.Position = UDim2.new(1, -150, 0.5, 0)
		buy.Size = UDim2.fromOffset(68, 32)
		buy.Activated:Connect(function()
			buyRemote:FireServer(id)
		end)

		if not def.NoSell and not def.GemPrice then
			local sell = makeButton(row, "Sell", Color3.fromRGB(255, 150, 120))
			sell.AnchorPoint = Vector2.new(0, 0.5)
			sell.Position = UDim2.new(1, -222, 0.5, 0)
			sell.Size = UDim2.fromOffset(62, 32)
			sell.Activated:Connect(function()
				sellRemote:FireServer(id)
			end)
		end

		local place = makeButton(row, "Place", Color3.fromRGB(120, 180, 255))
		place.AnchorPoint = Vector2.new(0, 0.5)
		place.Position = UDim2.new(1, -76, 0.5, 0)
		place.Size = UDim2.fromOffset(66, 32)
		place.Activated:Connect(function()
			require(script.Parent.Placement).Start(id)
		end)
	end

	-- Toast notifications
	local toast = makeLabel(gui, "", 18, Color3.new(1, 1, 1), true)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 24)
	toast.Size = UDim2.fromOffset(460, 36)
	toast.TextXAlignment = Enum.TextXAlignment.Center
	toast.BackgroundTransparency = 0.25
	toast.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	toast.Visible = false
	corner(toast, 8)

	local toastToken = 0
	notifyRemote.OnClientEvent:Connect(function(text)
		toastToken += 1
		local mine = toastToken
		toast.Text = tostring(text)
		toast.Visible = false -- change22: ab Toast.luau notifications dikhata hai
		task.delay(2.5, function()
			if toastToken == mine then
				toast.Visible = false
			end
		end)
	end)

	-- State from server
	stateRemote.OnClientEvent:Connect(function(state)
		local inventory = state and state.Inventory or {}
		for id, label in ownedLabels do
			label.Text = `Owned: {inventory[id] or 0}  -  earns {Income.PerSecond[id] or 0}/s`
		end
	end)

	-- Coins from leaderstats
	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coinsLabel.Text = `Coins: {coins.Value}`
		coins.Changed:Connect(function(value)
			coinsLabel.Text = `Coins: {value}`
		end)
	end)

	-- Open / close
	local function setOpen(open: boolean)
		panel.Visible = open
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then
			setOpen(not panel.Visible)
		end
	end)

	requestState:FireServer()
end

return ShopUI
