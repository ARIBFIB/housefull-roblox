--!nonstrict
-- ProgressUI: "House" window (press H) to upgrade the house and to Rebirth.
-- The client only displays and asks; the server checks everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Progression = require(ReplicatedStorage.Shared.Progression)

local ProgressUI = {}

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 210, 80)
local GREY = Color3.fromRGB(170, 175, 190)
local BTN_READY = Color3.fromRGB(110, 210, 120)
local BTN_LOCKED = Color3.fromRGB(110, 115, 125)
local BTN_REBIRTH = Color3.fromRGB(255, 160, 120)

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
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local function makeButton(parent: Instance, text: string, color: Color3)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.TextColor3 = Color3.fromRGB(20, 20, 20)
	button.BackgroundColor3 = color
	button.AutoButtonColor = true
	button.Parent = parent
	corner(button, 8)
	return button
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local withCommas = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (withCommas:gsub("^,", ""))
end

local function statsText(def): string
	return `Furniture limit: {def.MaxFurniture}\nIncome Jar holds: {def.JarHours}h of income\nFurniture income: x{def.IncomeMult}`
end

function ProgressUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local progressAction = remotes:WaitForChild("ProgressAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullProgress"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Button next to Shop and Store
	local toggle = makeButton(gui, "House (H)", Color3.fromRGB(255, 190, 130))
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 292, 1, -16)
	toggle.Size = UDim2.fromOffset(130, 44)
	toggle.TextSize = 18

	-- Panel (centered)
	local panel = Instance.new("Frame")
	panel.Name = "ProgressPanel"
	panel.Visible = false
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(460, 540)
	panel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	panel.Parent = gui
	corner(panel, 12)

	local title = makeLabel(panel, "My House", 22, WHITE, true)
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(0.5, 0, 0, 32)

	local close = makeButton(panel, "X", Color3.fromRGB(230, 90, 90))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(34, 30)

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromOffset(14, 50)
	content.Size = UDim2.new(1, -28, 1, -62)
	content.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = content

	local order = 0
	local function add(inst: GuiObject, height: number)
		order += 1
		inst.LayoutOrder = order
		inst.Size = UDim2.new(1, 0, 0, height)
		return inst
	end

	local currentTitle = add(makeLabel(content, "", 19, GOLD, true), 26)
	local currentStats = add(makeLabel(content, "", 14, WHITE), 54)
	local nextTitle = add(makeLabel(content, "", 16, WHITE, true), 24)
	local nextStats = add(makeLabel(content, "", 14, GREY), 54)
	local upgradeButton = add(makeButton(content, "", BTN_READY), 42)
	local rebirthHeader = add(makeLabel(content, "Move to a new neighborhood", 19, GOLD, true), 30)
	local rebirthInfo = add(makeLabel(content, "", 14, WHITE), 110)
	local rebirthButton = add(makeButton(content, "", BTN_REBIRTH), 42)

	local confirmUntil = 0

	local function coins(): number
		local stats = player:FindFirstChild("leaderstats")
		local value = stats and stats:FindFirstChild("Coins")
		return value and value.Value or 0
	end

	local function refresh()
		local level = Progression.ClampLevel(player:GetAttribute("HouseLevel") or 1)
		local rebirths = player:GetAttribute("Rebirths") or 0
		local balance = coins()
		local def = Progression.Levels[level]

		currentTitle.Text = `Lv {level} - {def.Name}`
		currentStats.Text = statsText(def)

		local nextDef = Progression.Levels[level + 1]
		if nextDef then
			nextTitle.Text = `Next: Lv {level + 1} - {nextDef.Name}`
			nextStats.Text = statsText(nextDef)
			upgradeButton.Text = `Upgrade  -  {formatNumber(nextDef.Cost)} coins`
			upgradeButton.BackgroundColor3 = if balance >= nextDef.Cost then BTN_READY else BTN_LOCKED
			upgradeButton.Visible = true
		else
			nextTitle.Text = "Your house is fully upgraded!"
			nextStats.Text = "You can move to a bigger neighborhood below."
			upgradeButton.Visible = false
		end

		local cost = Progression.RebirthCost(rebirths)
		local bonusNow = math.floor(Progression.RebirthBonus(rebirths) * 100)
		local bonusGain = math.floor(Progression.Rebirth.BonusPerRebirth * 100)
		rebirthInfo.Text = `Neighborhood: {Progression.NeighborhoodName(rebirths)}\nMoves so far: {rebirths}   Permanent coin bonus: +{bonusNow}%\nNeeds: Lv {#Progression.Levels} house and {formatNumber(cost)} coins\nReward: +{bonusGain}% permanent coin bonus and +{Progression.Rebirth.GemsPerRebirth} gems.\nResets your coins, furniture and house level.`

		local canRebirth = level >= #Progression.Levels and balance >= cost
		if os.clock() < confirmUntil then
			rebirthButton.Text = "Click again to confirm!"
		else
			rebirthButton.Text = `Move to {Progression.NeighborhoodName(rebirths + 1)}`
		end
		rebirthButton.BackgroundColor3 = if canRebirth then BTN_REBIRTH else BTN_LOCKED
	end

	-- change33: Rebirth preview dialog (kya jayega / kya rahega / kya milega). Confirm par hi server ko "Rebirth" jata hai.
	local dialog = Instance.new("Frame")
	dialog.Name = "RebirthPreview"
	dialog.Visible = false
	dialog.ZIndex = 5
	dialog.Position = UDim2.fromOffset(10, 48)
	dialog.Size = UDim2.new(1, -20, 1, -58)
	dialog.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	dialog.Parent = panel
	corner(dialog, 10)

	local dialogTitle = makeLabel(dialog, "", 20, GOLD, true)
	dialogTitle.Position = UDim2.fromOffset(12, 10)
	dialogTitle.Size = UDim2.new(1, -24, 0, 28)

	local dialogBody = makeLabel(dialog, "", 14, WHITE)
	dialogBody.RichText = true
	dialogBody.Position = UDim2.fromOffset(12, 44)
	dialogBody.Size = UDim2.new(1, -24, 1, -110)

	local dialogCancel = makeButton(dialog, "Cancel", Color3.fromRGB(150, 155, 168))
	dialogCancel.AnchorPoint = Vector2.new(0, 1)
	dialogCancel.Position = UDim2.new(0, 12, 1, -12)
	dialogCancel.Size = UDim2.new(0.4, -16, 0, 42)

	local dialogConfirm = makeButton(dialog, "Yes, move!", BTN_REBIRTH)
	dialogConfirm.AnchorPoint = Vector2.new(1, 1)
	dialogConfirm.Position = UDim2.new(1, -12, 1, -12)
	dialogConfirm.Size = UDim2.new(0.6, -16, 0, 42)

	local function showRebirthPreview()
		local rebirths = player:GetAttribute("Rebirths") or 0
		local cost = Progression.RebirthCost(rebirths)
		local gainPercent = math.floor(Progression.Rebirth.BonusPerRebirth * 100)
		local nowPercent = math.floor(Progression.RebirthBonus(rebirths) * 100)
		local afterPercent = math.floor(Progression.RebirthBonus(rebirths + 1) * 100)
		dialogTitle.Text = `Move to {Progression.NeighborhoodName(rebirths + 1)}?`
		dialogBody.Text = `<font color="#ff8a8a"><b>You lose</b></font>\n- ALL your coins (the move costs {formatNumber(cost)})\n- All furniture and the Income Jar\n- Your house level (back to Lv 1)\n\n<font color="#8aff9a"><b>You keep</b></font>\n- Gems, passes and boosts\n- Pets, upgrades, facilities and decor\n- Titles, quests and daily streak\n\n<font color="#ffd250"><b>You get</b></font>\n- Permanent coin bonus: +{nowPercent}% -> +{afterPercent}% (+{gainPercent}%)\n- +{Progression.Rebirth.GemsPerRebirth} gems\n- Next move will cost {formatNumber(Progression.RebirthCost(rebirths + 1))} coins`
		dialog.Visible = true
	end

	dialogCancel.Activated:Connect(function()
		dialog.Visible = false
	end)
	dialogConfirm.Activated:Connect(function()
		dialog.Visible = false
		progressAction:FireServer("Rebirth")
	end)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then
			dialog.Visible = false
		end
	end)

	upgradeButton.Activated:Connect(function()
		progressAction:FireServer("Upgrade")
	end)

	rebirthButton.Activated:Connect(function()
		local level = Progression.ClampLevel(player:GetAttribute("HouseLevel") or 1)
		local cost = Progression.RebirthCost(player:GetAttribute("Rebirths") or 0)
		local eligible = level >= #Progression.Levels and coins() >= cost
		if not eligible then
			progressAction:FireServer("Rebirth") -- the server explains what is missing
			return
		end
		showRebirthPreview() -- change33
	end)

	player:GetAttributeChangedSignal("HouseLevel"):Connect(refresh)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local value = stats:WaitForChild("Coins")
		value.Changed:Connect(refresh)
		refresh()
	end)
	refresh()

	-- Open / close (closes the other panels so they never overlap)
	local function setOpen(open: boolean)
		panel.Visible = open
		if open then
			refresh()
			local shopGui = player.PlayerGui:FindFirstChild("HousefullUI")
			local shopPanel = shopGui and shopGui:FindFirstChild("ShopPanel")
			if shopPanel then
				shopPanel.Visible = false
			end
			local storeGui = player.PlayerGui:FindFirstChild("HousefullStore")
			local storePanel = storeGui and storeGui:FindFirstChild("StorePanel")
			if storePanel then
				storePanel.Visible = false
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
		if not processed and input.KeyCode == Enum.KeyCode.H then
			setOpen(not panel.Visible)
		end
	end)
end

return ProgressUI
