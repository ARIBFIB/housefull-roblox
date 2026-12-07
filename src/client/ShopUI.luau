--!nonstrict
-- ShopUI (change9): shop button + panel, ab UIKit design system se. Buy / Sell / Place har furniture ke liye.
-- Tabs: All / Coins / Gems / Event. Buy button: coins / gems kam ho to disabled + wajah; event band ho to Locked.
-- Asli price aur discount server tay karta hai; client sirf "pakka nahi kharid sakte" wali halat band karta hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Furniture = require(ReplicatedStorage.Shared.Furniture)
local Income = require(ReplicatedStorage.Shared.Income)
local Skills = require(ReplicatedStorage.Shared.Skills)
local Events = require(ReplicatedStorage.Shared.Events)
local UIKit = require(script.Parent.UIKit)

local ShopUI = {}

local ROW_HEIGHT = 60
local GAP = Theme.Space.S
local EVENT_TINT = Color3.fromRGB(62, 42, 86)
local GEM_TINT = Color3.fromRGB(36, 52, 74)

-- Bargain Hunter skill se sabse bada discount (Skills.luau): is se kam coins par kharidna pakka nahi ho sakta
local function maxDiscount(): number
	local def = Skills.ById.BargainHunter
	return if def then def.Per * def.Max else 0
end

function ShopUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local buyRemote = remotes:WaitForChild("BuyFurniture")
	local sellRemote = remotes:WaitForChild("SellFurniture")
	local stateRemote = remotes:WaitForChild("StateUpdate")
	local requestState = remotes:WaitForChild("RequestState")

	-- Naam "HousefullUI" / "ShopPanel" mat badalna: MenuBar, Placement, StoreUI aur ProgressUI inhe naam se dhoondte hain
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "ShopToggle", Text = "Shop (B)", Variant = "Upgrade" })

	local panel, content = UIKit.Panel(gui, {
		Name = "ShopPanel",
		Title = "Furniture Shop",
		Size = UDim2.fromOffset(480, 460),
	})

	local coinsLabel = UIKit.Text(panel, "Coins: 0", "Currency", Theme.Colors.Accent)
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -52, 0, 14)
	coinsLabel.Size = UDim2.fromOffset(150, 24)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local filter = "all"
	local rows = {}

	local function matches(def): boolean
		if filter == "coins" then
			return def.GemPrice == nil and def.Event == nil
		elseif filter == "gems" then
			return def.GemPrice ~= nil
		elseif filter == "event" then
			return def.Event ~= nil
		end
		return true
	end

	UIKit.Tabs(content, {
		Tabs = {
			{ Id = "all", Text = "All" },
			{ Id = "coins", Text = "Coins" },
			{ Id = "gems", Text = "Gems" },
			{ Id = "event", Text = "Event" },
		},
		Active = "all",
		OnChanged = function(id)
			filter = id
			for _, r in rows do
				r.card.Visible = matches(r.def)
			end
		end,
	})

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, Theme.Button.HeightCompact + GAP)
	list.Size = UDim2.new(1, 0, 1, -(Theme.Button.HeightCompact + GAP + 34))
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local hint = UIKit.Text(content, "Place: aim at your plot, click to confirm. R rotates. E pick up, F move. Sell gives 50% back. Purple = limited event item.", "Small", Theme.Colors.Muted)
	hint.AnchorPoint = Vector2.new(0, 1)
	hint.Position = UDim2.fromScale(0, 1)
	hint.Size = UDim2.new(1, 0, 0, 30)
	hint.TextWrapped = true
	hint.TextTruncate = Enum.TextTruncate.None

	-- Item rows
	for i, id in Furniture.Order do
		local def = Furniture.Items[id]
		local card = UIKit.Card(list, { Name = "Row_" .. id, Height = ROW_HEIGHT, LayoutOrder = i })
		if def.Event then
			card.BackgroundColor3 = EVENT_TINT
		elseif def.GemPrice then
			card.BackgroundColor3 = GEM_TINT
		end

		local name = UIKit.Text(card, def.Name, "Item", if def.GemPrice then Theme.Colors.Info else Theme.Colors.Text)
		name.Position = UDim2.fromOffset(10, 6)
		name.Size = UDim2.new(1, -240, 0, 22)

		local priceText = if def.GemPrice then `{def.GemPrice} gems` else `{def.Price} coins`
		local owned = UIKit.Text(card, `{priceText}  -  Owned: 0`, "Desc", Theme.Colors.Muted)
		owned.Position = UDim2.fromOffset(10, 32)
		owned.Size = UDim2.new(1, -240, 0, 18)

		local actions = Instance.new("Frame")
		actions.Name = "Actions"
		actions.BackgroundTransparency = 1
		actions.AnchorPoint = Vector2.new(1, 0.5)
		actions.Position = UDim2.new(1, -8, 0.5, 0)
		actions.Size = UDim2.fromOffset(224, 36)
		actions.Parent = card
		local actionList = Instance.new("UIListLayout")
		actionList.FillDirection = Enum.FillDirection.Horizontal
		actionList.HorizontalAlignment = Enum.HorizontalAlignment.Right
		actionList.VerticalAlignment = Enum.VerticalAlignment.Center
		actionList.Padding = UDim.new(0, 6)
		actionList.SortOrder = Enum.SortOrder.LayoutOrder
		actionList.Parent = actions

		if not def.NoSell and not def.GemPrice then
			UIKit.Button(actions, {
				Name = "Sell",
				Text = "Sell",
				Variant = "Danger",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(62, 34),
				OnClick = function()
					sellRemote:FireServer(id)
				end,
			})
		end

		local buy = UIKit.Button(actions, {
			Name = "Buy",
			Text = "Buy",
			Variant = if def.GemPrice then "Premium" else "Upgrade",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(68, 34),
			OnClick = function()
				buyRemote:FireServer(id)
			end,
		})

		UIKit.Button(actions, {
			Name = "Place",
			Text = "Place",
			Variant = "Primary",
			LayoutOrder = 3,
			Size = UDim2.fromOffset(66, 34),
			OnClick = function()
				require(script.Parent.Placement).Start(id)
			end,
		})

		rows[id] = { def = def, card = card, owned = owned, buy = buy, priceText = priceText, state = "" }
	end

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	-- Buy button ki halat: sirf badalne par UIKit ko chhuo (warna tween baar baar chalta hai)
	local function updateBuy(r)
		local def = r.def
		local state, reason
		if def.Event and not Events.IsActive(def.Event) then
			local ev = Events.List[def.Event]
			state, reason = "locked", `Only during {if ev then ev.Name else def.Event}`
		elseif def.GemPrice then
			local gems = player:GetAttribute("Gems") or 0
			if gems < def.GemPrice then
				state, reason = "poor", `Need {def.GemPrice - gems} more gems (you have {gems})`
			end
		else
			local coins = currentCoins()
			local lowest = math.max(1, math.floor(def.Price * (1 - maxDiscount()) + 0.5))
			if coins < lowest then
				state, reason = "poor", `Need {def.Price - coins} more coins (you have {coins})`
			end
		end
		state = state or "ok"
		local key = state .. (reason or "")
		if r.state == key then
			return
		end
		r.state = key
		if state == "locked" then
			UIKit.SetLocked(r.buy, reason)
		elseif state == "poor" then
			UIKit.SetLocked(r.buy, nil) -- pehle Locked text hatao
			r.buy.Text = "Buy"
			UIKit.SetEnabled(r.buy, false, reason)
		else
			UIKit.SetLocked(r.buy, nil)
			r.buy.Text = "Buy"
			UIKit.SetEnabled(r.buy, true)
		end
	end

	local inventory = {}
	local function refresh()
		coinsLabel.Text = `Coins: {currentCoins()}`
		for id, r in rows do
			r.owned.Text = `{r.priceText}  -  Owned: {inventory[id] or 0}  -  earns {Income.PerSecond[id] or 0}/s`
			updateBuy(r)
		end
	end

	-- State from server
	stateRemote.OnClientEvent:Connect(function(state)
		inventory = state and state.Inventory or {}
		refresh()
	end)

	player:GetAttributeChangedSignal("Gems"):Connect(refresh)
	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(refresh)
		refresh()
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

	refresh()
	requestState:FireServer()
end

return ShopUI
