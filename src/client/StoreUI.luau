--!nonstrict
-- StoreUI: Store window (press G) with passes, coin/gem packs and boosts, plus the gems / coin-bonus strip.
-- The client only displays and asks; the server prompts the purchase and grants the item.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Monetization = require(ReplicatedStorage.Shared.Monetization)

local StoreUI = {}

local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 175, 190)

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

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local withCommas = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (withCommas:gsub("^,", ""))
end

local function formatMultiplier(m: number): string
	return (string.format("x%.2f", m):gsub("%.?0+$", ""))
end

function StoreUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local storeAction = remotes:WaitForChild("StoreAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullStore"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Gems / coin bonus strip (bottom right)
	local strip = Instance.new("Frame")
	strip.AnchorPoint = Vector2.new(1, 1)
	strip.Position = UDim2.new(1, -16, 1, -16)
	strip.Size = UDim2.fromOffset(220, 78)
	strip.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	strip.BackgroundTransparency = 0.15
	strip.Parent = gui
	strip.Visible = false -- change23: ab HudPanel ye sab dikhata hai
	corner(strip, 10)

	local gemsLabel = makeLabel(strip, "Gems: 0", 17, Color3.fromRGB(120, 220, 255), true)
	gemsLabel.Position = UDim2.fromOffset(10, 6)
	gemsLabel.Size = UDim2.new(1, -20, 0, 22)

	local multLabel = makeLabel(strip, "Coin bonus: x1", 14, Color3.fromRGB(255, 210, 80), true)
	multLabel.Position = UDim2.fromOffset(10, 30)
	multLabel.Size = UDim2.new(1, -20, 0, 20)

	local boostLabel = makeLabel(strip, "", 13, Color3.fromRGB(120, 230, 140), true)
	boostLabel.Position = UDim2.fromOffset(10, 52)
	boostLabel.Size = UDim2.new(1, -20, 0, 20)

	-- Store button (next to the Shop button)
	local toggle = makeButton(gui, "Store (G)", Color3.fromRGB(120, 220, 255))
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 154, 1, -16)
	toggle.Size = UDim2.fromOffset(130, 44)
	toggle.TextSize = 18

	-- Panel (centered)
	local panel = Instance.new("Frame")
	panel.Name = "StorePanel"
	panel.Visible = false
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(460, 500)
	panel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	panel.Parent = gui
	corner(panel, 12)

	local title = makeLabel(panel, "Store", 22, WHITE, true)
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(0.5, 0, 0, 32)

	local close = makeButton(panel, "X", Color3.fromRGB(230, 90, 90))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(34, 30)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(8, 46)
	list.Size = UDim2.new(1, -16, 1, -56)
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local function addSection(text: string)
		local header = makeLabel(list, text, 16, Color3.fromRGB(255, 210, 80), true)
		header.Size = UDim2.new(1, -8, 0, 26)
		header.LayoutOrder = nextOrder()
	end

	local function addRow(name: string, desc: string, buttonText: string, color: Color3, onClick)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 62)
		row.BackgroundColor3 = Color3.fromRGB(42, 45, 56)
		row.LayoutOrder = nextOrder()
		row.Parent = list
		corner(row, 8)

		local nameLabel = makeLabel(row, name, 15, WHITE, true)
		nameLabel.Position = UDim2.fromOffset(10, 6)
		nameLabel.Size = UDim2.new(1, -130, 0, 20)

		local descLabel = makeLabel(row, desc, 12, GREY)
		descLabel.Position = UDim2.fromOffset(10, 28)
		descLabel.Size = UDim2.new(1, -130, 0, 30)
		descLabel.TextWrapped = true
		descLabel.TextYAlignment = Enum.TextYAlignment.Top

		local button = makeButton(row, buttonText, color)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -8, 0.5, 0)
		button.Size = UDim2.fromOffset(104, 34)
		button.Activated:Connect(onClick)
		return button
	end

	local ROBUX_COLOR = Color3.fromRGB(110, 210, 120)
	local GEM_COLOR = Color3.fromRGB(120, 220, 255)

	-- Passes
	addSection("Upgrades (buy once)")
	local passButtons = {}
	for _, key in Monetization.PassOrder do
		local def = Monetization.Passes[key]
		passButtons[key] = addRow(def.Name, def.Desc, `R$ {def.Price}`, ROBUX_COLOR, function()
			storeAction:FireServer("Pass", key)
		end)
	end

	-- Robux products
	addSection("Packs and boosts")
	for _, key in Monetization.ProductOrder do
		local def = Monetization.Products[key]
		addRow(def.Name, def.Desc, `R$ {def.Price}`, ROBUX_COLOR, function()
			storeAction:FireServer("Product", key)
		end)
	end

	-- Gem shop
	addSection("Spend your gems")
	for _, key in Monetization.GemShopOrder do
		local def = Monetization.GemShop[key]
		addRow(def.Name, def.Desc, `{def.GemPrice} Gems`, GEM_COLOR, function()
			storeAction:FireServer("Gems", key)
		end)
	end

	-- Refresh helpers
	local function refreshPasses()
		for key, button in passButtons do
			local def = Monetization.Passes[key]
			if player:GetAttribute("Owns_" .. key) then
				button.Text = "Owned"
				button.BackgroundColor3 = Color3.fromRGB(90, 100, 95)
				button.AutoButtonColor = false
			else
				button.Text = `R$ {def.Price}`
				button.BackgroundColor3 = ROBUX_COLOR
				button.AutoButtonColor = true
			end
		end
	end

	local function refreshStrip()
		gemsLabel.Text = `Gems: {formatNumber(player:GetAttribute("Gems") or 0)}`
		multLabel.Text = `Coin bonus: {formatMultiplier(player:GetAttribute("CoinMultiplier") or 1)}`
	end

	for key in Monetization.Passes do
		player:GetAttributeChangedSignal("Owns_" .. key):Connect(refreshPasses)
	end
	player:GetAttributeChangedSignal("Gems"):Connect(refreshStrip)
	player:GetAttributeChangedSignal("CoinMultiplier"):Connect(refreshStrip)
	refreshPasses()
	refreshStrip()

	-- Boost countdown
	task.spawn(function()
		while gui.Parent do
			local remaining = math.floor((player:GetAttribute("BoostUntil") or 0) - os.time())
			if remaining > 0 then
				boostLabel.Text = string.format("Boost: %d:%02d left", math.floor(remaining / 60), remaining % 60)
			else
				boostLabel.Text = ""
			end
			task.wait(1)
		end
	end)

	-- Open / close (closes the furniture shop panel so they never overlap)
	local function setOpen(open: boolean)
		panel.Visible = open
		if open then
			local progressGui = player.PlayerGui:FindFirstChild("HousefullProgress")
			local progressPanel = progressGui and progressGui:FindFirstChild("ProgressPanel")
			if progressPanel then
				progressPanel.Visible = false
			end
		end
		if open then
			local shopGui = player.PlayerGui:FindFirstChild("HousefullUI")
			local shopPanel = shopGui and shopGui:FindFirstChild("ShopPanel")
			if shopPanel then
				shopPanel.Visible = false
			end
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.G then
			setOpen(not panel.Visible)
		end
	end)
end

return StoreUI
