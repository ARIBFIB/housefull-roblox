--!nonstrict
-- EquipmentUI (change2 / Module 38): "Gear" button + panel. 3 slot cards, inventory list (filter + sorted by rarity),
-- item details with compare against what you wear, Equip / Unequip / Lock / Sell, and a coin Gear shop tab.
-- change3: Upgrade (coins + Enhancement Stones, shows next-level stats), Evolve (next rarity), stone shop, upgrade / evolve effects.
-- Server decides everything (EquipAction remote). Data arrives from the server (EquipData remote).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Equipment)

local EquipmentUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local PANEL = Color3.fromRGB(24, 26, 34)
local ROW = Color3.fromRGB(42, 45, 56)
local ROW_ON = Color3.fromRGB(66, 70, 92)
local MUTED = Color3.fromRGB(170, 175, 190)
local WHITE = Color3.new(1, 1, 1)
local TweenService = game:GetService("TweenService")

local TABS = { "All", "Tool", "Accessory", "Charm", "Shop" }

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
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, color: Color3)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = WHITE
	b.Parent = parent
	corner(b, 8)
	return b
end

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function pct(v: number): number
	return math.floor(v * 1000 + 0.5) / 10
end

function EquipmentUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local dataRemote = remotes:WaitForChild("EquipData")
	local actionRemote = remotes:WaitForChild("EquipAction")
	local requestRemote = remotes:WaitForChild("EquipRequest")
	local fxRemote = remotes:WaitForChild("EquipFX")

	local state = { Items = {}, Equipped = {}, Owned = {}, Bonus = {}, Stones = 0 }
	local byUid = {}
	local filter = "All"
	local selected = nil -- inventory uid
	local selectedShop = nil -- shop item id
	local sellArmed = nil

	-- MenuBar finds the first TextButton of this gui as the toggle and the panel by name
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullEquipment"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = button(gui, "Gear", Color3.fromRGB(70, 100, 170))
	toggle.Name = "EquipToggle"
	toggle.Size = UDim2.fromOffset(100, 40)

	local panel = Instance.new("Frame")
	panel.Name = "EquipPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(580, 570)
	panel.BackgroundColor3 = PANEL
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Gear", 22, WHITE)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 28)

	local close = button(panel, "X", Color3.fromRGB(70, 72, 84))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(30, 30)

	local bonusText = label(panel, "", 14, GREEN)
	bonusText.Position = UDim2.fromOffset(16, 40)
	bonusText.Size = UDim2.new(1, -32, 0, 18)

	local nextText = label(panel, "", 13, MUTED, Enum.Font.Gotham)
	nextText.Position = UDim2.fromOffset(16, 58)
	nextText.Size = UDim2.fromOffset(360, 16)

	local stonesText = label(panel, "", 13, GOLD)
	stonesText.Position = UDim2.fromOffset(384, 58)
	stonesText.Size = UDim2.fromOffset(180, 16)
	stonesText.TextXAlignment = Enum.TextXAlignment.Right

	-- Slot cards ---------------------------------------------------------
	local slotCards = {}
	for i, slot in Equipment.Slots do
		local card = Instance.new("TextButton")
		card.AutoButtonColor = true
		card.Text = ""
		card.BackgroundColor3 = ROW
		card.Position = UDim2.fromOffset(16 + (i - 1) * 184, 82)
		card.Size = UDim2.fromOffset(172, 70)
		card.Parent = panel
		corner(card, 8)
		local head = label(card, slot, 12, MUTED, Enum.Font.GothamBold)
		head.Position = UDim2.fromOffset(10, 6)
		head.Size = UDim2.new(1, -20, 0, 14)
		local name = label(card, "Empty", 14, WHITE)
		name.Position = UDim2.fromOffset(10, 22)
		name.Size = UDim2.new(1, -20, 0, 20)
		local stat = label(card, Equipment.SlotNote[slot], 12, MUTED, Enum.Font.Gotham)
		stat.Position = UDim2.fromOffset(10, 44)
		stat.Size = UDim2.new(1, -20, 0, 18)
		slotCards[slot] = { Card = card, Name = name, Stat = stat }
		card.MouseButton1Click:Connect(function()
			local uid = state.Equipped[slot]
			if uid then
				if filter == "Shop" then
					filter = "All"
				end
				selected = uid
				sellArmed = nil
				EquipmentUI._refresh()
			end
		end)
	end

	-- Tabs ----------------------------------------------------------------
	local tabButtons = {}
	for i, name in TABS do
		local b = button(panel, name, ROW)
		b.Position = UDim2.fromOffset(16 + (i - 1) * 108, 160)
		b.Size = UDim2.fromOffset(100, 28)
		b.TextSize = 13
		tabButtons[name] = b
		b.MouseButton1Click:Connect(function()
			filter = name
			sellArmed = nil
			EquipmentUI._refresh()
		end)
	end

	-- List ----------------------------------------------------------------
	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(16, 196)
	list.Size = UDim2.fromOffset(262, 358)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	-- Detail pane ---------------------------------------------------------
	local detail = Instance.new("Frame")
	detail.Position = UDim2.fromOffset(290, 196)
	detail.Size = UDim2.fromOffset(274, 358)
	detail.BackgroundColor3 = ROW
	detail.Parent = panel
	corner(detail, 10)

	local dName = label(detail, "", 18, WHITE)
	dName.Position = UDim2.fromOffset(12, 8)
	dName.Size = UDim2.new(1, -24, 0, 24)
	local dSub = label(detail, "", 13, MUTED)
	dSub.Position = UDim2.fromOffset(12, 32)
	dSub.Size = UDim2.new(1, -24, 0, 16)

	local dScroll = Instance.new("ScrollingFrame")
	dScroll.Position = UDim2.fromOffset(12, 54)
	dScroll.Size = UDim2.new(1, -24, 0, 142)
	dScroll.BackgroundTransparency = 1
	dScroll.BorderSizePixel = 0
	dScroll.ScrollBarThickness = 4
	dScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	dScroll.CanvasSize = UDim2.new()
	dScroll.Parent = detail
	local dBody = label(dScroll, "", 13, WHITE, Enum.Font.Gotham)
	dBody.Size = UDim2.new(1, -8, 0, 0)
	dBody.AutomaticSize = Enum.AutomaticSize.Y
	dBody.TextWrapped = true
	dBody.TextYAlignment = Enum.TextYAlignment.Top
	dBody.RichText = true
	dBody.TextTruncate = Enum.TextTruncate.None

	local mainBtn = button(detail, "", GREEN)
	mainBtn.Position = UDim2.fromOffset(12, 204)
	mainBtn.Size = UDim2.new(1, -24, 0, 28)
	local upBtn = button(detail, "", Color3.fromRGB(70, 100, 170))
	upBtn.Position = UDim2.fromOffset(12, 237)
	upBtn.Size = UDim2.new(1, -24, 0, 28)
	upBtn.TextSize = 13
	local evoBtn = button(detail, "", Color3.fromRGB(150, 90, 200))
	evoBtn.Position = UDim2.fromOffset(12, 270)
	evoBtn.Size = UDim2.new(1, -24, 0, 28)
	evoBtn.TextSize = 13
	local lockBtn = button(detail, "Lock", Color3.fromRGB(80, 84, 110))
	lockBtn.Position = UDim2.fromOffset(12, 303)
	lockBtn.Size = UDim2.new(0.5, -16, 0, 28)
	local sellBtn = button(detail, "Sell", Color3.fromRGB(190, 80, 80))
	sellBtn.Position = UDim2.new(0.5, 4, 0, 303)
	sellBtn.Size = UDim2.new(0.5, -16, 0, 28)
	local hint = label(detail, "", 12, MUTED, Enum.Font.Gotham)
	hint.Position = UDim2.fromOffset(12, 335)
	hint.Size = UDim2.new(1, -24, 0, 18)

	-- Effect banner (upgrade = small, evolve = big gold)
	local banner = label(detail, "", 20, GOLD)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.45)
	banner.Size = UDim2.new(1, -20, 0, 40)
	banner.TextXAlignment = Enum.TextXAlignment.Center
	banner.TextStrokeTransparency = 0.3
	banner.ZIndex = 5
	banner.Visible = false
	local bannerScale = Instance.new("UIScale")
	bannerScale.Parent = banner

	local function statLines(def, lv: number): string
		local lines = {}
		local stats = Equipment.StatsOf(def, lv)
		for _, stat in Equipment.StatOrder do
			if stats[stat] then
				table.insert(lines, Equipment.StatLine(stat, stats[stat]))
			end
		end
		return table.concat(lines, "\n")
	end

	-- Difference between this item and what is worn in the same slot (green better, red worse)
	local function compareLines(def, lv: number, ownUid: string?): string
		local wornUid = state.Equipped[def.Slot]
		if wornUid == nil or wornUid == ownUid then
			return ""
		end
		local worn = byUid[wornUid]
		if not worn then
			return ""
		end
		local wornDef = Equipment.ById[worn.Id]
		local a, b = Equipment.StatsOf(def, lv), Equipment.StatsOf(wornDef, worn.Lv)
		local lines = { `<b>Compared with {wornDef.Name}:</b>` }
		for _, stat in Equipment.StatOrder do
			local d = (a[stat] or 0) - (b[stat] or 0)
			if math.abs(d) > 0.0001 then
				local col = d > 0 and "#78e68c" or "#ff7878"
				table.insert(lines, `<font color="{col}">{d > 0 and "+" or ""}{pct(d)}% {Equipment.StatNames[stat]}</font>`)
			end
		end
		if #lines == 1 then
			table.insert(lines, "Same stats.")
		end
		return table.concat(lines, "\n")
	end

	local function showEmpty(text: string)
		dName.Text = text
		dName.TextColor3 = MUTED
		dSub.Text = ""
		dBody.Text = ""
		mainBtn.Visible, upBtn.Visible, evoBtn.Visible, lockBtn.Visible, sellBtn.Visible = false, false, false, false, false
		hint.Text = ""
	end

	local function setBtn(btn, text: string, color: Color3)
		btn.Text = text
		btn.BackgroundColor3 = color
		btn.Visible = true
	end

	local function refreshDetail()
		mainBtn.Visible, upBtn.Visible, evoBtn.Visible, lockBtn.Visible, sellBtn.Visible = true, false, false, true, true
		if filter == "Shop" then
			lockBtn.Visible, sellBtn.Visible = false, false
			local lv = player:GetAttribute("PlayerLevel") or 1
			if selectedShop == "Stone1" or selectedShop == "Stone5" then
				local n = selectedShop == "Stone1" and 1 or 5
				dName.Text, dName.TextColor3 = `Enhancement Stone x{n}`, GOLD
				dSub.Text = `Material  -  you have {state.Stones}`
				dBody.Text = "Used to upgrade gear and to evolve it into a higher rarity.\n\nYou also get stones for every player level reward you claim."
				local cost = Equipment.StonePrice * n
				setBtn(mainBtn, `Buy for {cost} coins`, GREEN)
				hint.Text = "Coins are spent only when you press Buy."
				return
			end
			local def = selectedShop and Equipment.ById[selectedShop]
			if not def then
				showEmpty("Pick an item to see details")
				return
			end
			local rar = Equipment.RarityById[def.Rarity]
			dName.Text, dName.TextColor3 = def.Name, rar.Color
			dSub.Text = `{def.Rarity} {def.Slot}`
			local body = `{def.Desc}\n\n{statLines(def, 1)}`
			local cmp = compareLines(def, 1, nil)
			if cmp ~= "" then
				body ..= "\n\n" .. cmp
			end
			dBody.Text = body
			if state.Owned[def.Id] then
				setBtn(mainBtn, "Owned", GREY)
				hint.Text = "You already own this item."
			elseif lv < (def.ReqLevel or 1) then
				setBtn(mainBtn, `Need player level {def.ReqLevel}`, GREY)
				hint.Text = `You are level {lv}.`
			else
				setBtn(mainBtn, `Buy for {def.Price} coins`, GREEN)
				hint.Text = "Coins are spent only when you press Buy."
			end
			return
		end

		local item = selected and byUid[selected]
		if not item then
			showEmpty(#state.Items == 0 and "No gear yet. Reach player level 2!" or "Pick an item to see details")
			return
		end
		local def = Equipment.ById[item.Id]
		local rar = Equipment.RarityById[def.Rarity]
		local coins = (player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins") and player.leaderstats.Coins.Value) or 0
		local plv = player:GetAttribute("PlayerLevel") or 1
		dName.Text, dName.TextColor3 = def.Name .. " " .. Equipment.Stars(item.Lv), rar.Color
		dSub.Text = `{def.Rarity} {def.Slot}  -  item level {item.Lv}/{Equipment.MaxLevel}`

		local body = `{def.Desc}\n\n<b>Now:</b>\n{statLines(def, item.Lv)}`
		local cost = Equipment.UpgradeCost(def, item.Lv)
		if cost then
			body ..= `\n\n<b>At level {item.Lv + 1}:</b>\n<font color="#78e68c">{statLines(def, item.Lv + 1)}</font>`
		end
		local cmp = compareLines(def, item.Lv, item.Uid)
		if cmp ~= "" then
			body ..= "\n\n" .. cmp
		end
		local evo = Equipment.Evolutions[item.Id]
		if evo then
			local to = Equipment.ById[evo.To]
			body ..= `\n\n<b>Evolves into <font color="{hex(Equipment.RarityById[to.Rarity].Color)}">{to.Name}</font> ({to.Rarity}):</b>\nitem level {evo.ItemLevel}, player level {evo.PlayerLevel}, {evo.Coins} coins, {evo.Stones} stones. Starts at item level {Equipment.EvolveStartLevel}:\n{statLines(to, Equipment.EvolveStartLevel)}`
		end
		body ..= `\n\n<font color="{hex(MUTED)}">{Equipment.SourceText(def)}</font>`
		dBody.Text = body

		local worn = state.Equipped[def.Slot] == item.Uid
		if worn then
			setBtn(mainBtn, "Unequip", Color3.fromRGB(110, 114, 140))
		else
			setBtn(mainBtn, "Equip", GREEN)
		end

		if cost then
			local ok = coins >= cost.Coins and state.Stones >= cost.Stones
			setBtn(upBtn, `Upgrade to Lv{item.Lv + 1}: {cost.Coins} coins + {cost.Stones} stones`, ok and Color3.fromRGB(70, 100, 170) or GREY)
		else
			setBtn(upBtn, "Max item level", GREY)
		end
		if evo then
			local ready = item.Lv >= evo.ItemLevel and plv >= evo.PlayerLevel and coins >= evo.Coins and state.Stones >= evo.Stones
			setBtn(evoBtn, ready and "Evolve now!" or `Evolve (item Lv{evo.ItemLevel}, player Lv{evo.PlayerLevel})`, ready and Color3.fromRGB(150, 90, 200) or GREY)
		end

		lockBtn.Text = item.Locked and "Unlock" or "Lock"
		local value = Equipment.SellValue(def)
		if worn or item.Locked then
			sellBtn.Text, sellBtn.BackgroundColor3 = "Sell", GREY
			hint.Text = worn and "Unequip before selling." or "Locked items cannot be sold."
		elseif sellArmed == item.Uid then
			sellBtn.Text, sellBtn.BackgroundColor3 = "Tap to confirm", Color3.fromRGB(220, 70, 70)
			hint.Text = `Sells for {value} coins. Upgrades are not refunded.`
		else
			sellBtn.Text, sellBtn.BackgroundColor3 = `Sell {value}`, Color3.fromRGB(190, 80, 80)
			hint.Text = ""
		end
	end

	local function addRow(order: number, name: string, sub: string, color: Color3, picked: boolean, onClick)
		local row = Instance.new("TextButton")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, 44)
		row.BackgroundColor3 = picked and ROW_ON or ROW
		row.Text = ""
		row.Parent = list
		corner(row, 8)
		local bar = Instance.new("Frame")
		bar.Position = UDim2.fromOffset(6, 6)
		bar.Size = UDim2.fromOffset(5, 32)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.Parent = row
		corner(bar, 3)
		local t = label(row, name, 14, WHITE)
		t.Position = UDim2.fromOffset(18, 4)
		t.Size = UDim2.new(1, -26, 0, 18)
		local s = label(row, sub, 12, MUTED, Enum.Font.Gotham)
		s.Position = UDim2.fromOffset(18, 23)
		s.Size = UDim2.new(1, -26, 0, 16)
		row.MouseButton1Click:Connect(onClick)
	end

	local function refreshList()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if filter == "Shop" then
			local lv = player:GetAttribute("PlayerLevel") or 1
			local shop = {}
			for _, def in Equipment.Items do
				if def.Price then
					table.insert(shop, def)
				end
			end
			table.sort(shop, function(a, b)
				return a.Price < b.Price
			end)
			for i, n in { 1, 5 } do
				local id = `Stone{n}`
				addRow(i, `Enhancement Stone x{n}`, `{Equipment.StonePrice * n} coins  -  material`, GOLD, selectedShop == id, function()
					selectedShop = id
					EquipmentUI._refresh()
				end)
			end
			for i, def in shop do
				i += 2
				local sub = state.Owned[def.Id] and "Owned" or `{def.Price} coins  -  level {def.ReqLevel}`
				if not state.Owned[def.Id] and lv < def.ReqLevel then
					sub = `Locked until level {def.ReqLevel}`
				end
				addRow(i, def.Name, sub, Equipment.RarityById[def.Rarity].Color, selectedShop == def.Id, function()
					selectedShop = def.Id
					EquipmentUI._refresh()
				end)
			end
			return
		end
		local shown = {}
		for _, item in state.Items do
			if filter == "All" or Equipment.ById[item.Id].Slot == filter then
				table.insert(shown, item)
			end
		end
		-- Sort: rarest first, then higher item level, then name
		table.sort(shown, function(a, b)
			local da, db = Equipment.ById[a.Id], Equipment.ById[b.Id]
			local ra, rb = Equipment.RarityIndex[da.Rarity], Equipment.RarityIndex[db.Rarity]
			if ra ~= rb then
				return ra > rb
			end
			if a.Lv ~= b.Lv then
				return a.Lv > b.Lv
			end
			return da.Name < db.Name
		end)
		for i, item in shown do
			local def = Equipment.ById[item.Id]
			local sub = `{def.Rarity} {def.Slot}  Lv{item.Lv}`
			if item.Lv >= Equipment.MaxLevel and Equipment.Evolutions[item.Id] then
				sub ..= "  [can evolve]"
			end
			if state.Equipped[def.Slot] == item.Uid then
				sub ..= "  [worn]"
			end
			if item.Locked then
				sub ..= "  [locked]"
			end
			addRow(i, def.Name .. " " .. Equipment.Stars(item.Lv), sub, Equipment.RarityById[def.Rarity].Color, selected == item.Uid, function()
				selected = item.Uid
				sellArmed = nil
				EquipmentUI._refresh()
			end)
		end
		if #shown == 0 then
			local empty = label(list, "Nothing here yet.", 13, MUTED, Enum.Font.Gotham)
			empty.Size = UDim2.new(1, 0, 0, 24)
		end
	end

	function EquipmentUI._refresh()
		byUid = {}
		for _, item in state.Items do
			byUid[item.Uid] = item
		end
		if selected and not byUid[selected] then
			selected = nil
		end
		if filter ~= "Shop" and not selected then
			-- show something useful: the first worn item
			for _, slot in Equipment.Slots do
				if state.Equipped[slot] and byUid[state.Equipped[slot]] then
					selected = state.Equipped[slot]
					break
				end
			end
		end

		local b = state.Bonus
		bonusText.Text = `{Equipment.StatLine("CoinMult", b.CoinMult or 0)}   |   {Equipment.StatLine("IncomeMult", b.IncomeMult or 0)}   |   {Equipment.StatLine("JarSize", b.JarSize or 0)}`
		stonesText.Text = `Stones: {state.Stones}`
		local claimed = player:GetAttribute("PlayerClaimed") or 1
		local level, def = Equipment.NextDrop(claimed)
		nextText.Text = def and `Next gear reward: {def.Name} at player level {level}` or "You have every level-reward gear piece."

		for slot, ui in slotCards do
			local uid = state.Equipped[slot]
			local item = uid and byUid[uid]
			if item then
				local def2 = Equipment.ById[item.Id]
				ui.Name.Text = def2.Name .. " " .. Equipment.Stars(item.Lv)
				ui.Name.TextColor3 = Equipment.RarityById[def2.Rarity].Color
				ui.Stat.Text = statLines(def2, item.Lv):gsub("\n", ", ")
			else
				ui.Name.Text = "Empty"
				ui.Name.TextColor3 = MUTED
				ui.Stat.Text = Equipment.SlotNote[slot]
			end
		end
		for name, tab in tabButtons do
			tab.BackgroundColor3 = name == filter and Color3.fromRGB(70, 100, 170) or ROW
		end
		refreshList()
		refreshDetail()
	end

	mainBtn.MouseButton1Click:Connect(function()
		if filter == "Shop" then
			if selectedShop == "Stone1" or selectedShop == "Stone5" then
				actionRemote:FireServer("BuyStone", selectedShop == "Stone1" and "1" or "5")
				return
			end
			local def = selectedShop and Equipment.ById[selectedShop]
			if def and not state.Owned[def.Id] and (player:GetAttribute("PlayerLevel") or 1) >= (def.ReqLevel or 1) then
				actionRemote:FireServer("Buy", def.Id)
			end
			return
		end
		local item = selected and byUid[selected]
		if not item then
			return
		end
		local def = Equipment.ById[item.Id]
		if state.Equipped[def.Slot] == item.Uid then
			actionRemote:FireServer("Unequip", def.Slot)
		else
			actionRemote:FireServer("Equip", item.Uid)
		end
	end)
	upBtn.MouseButton1Click:Connect(function()
		if filter ~= "Shop" and selected and byUid[selected] then
			actionRemote:FireServer("Upgrade", selected)
		end
	end)
	evoBtn.MouseButton1Click:Connect(function()
		if filter ~= "Shop" and selected and byUid[selected] then
			actionRemote:FireServer("Evolve", selected)
		end
	end)
	lockBtn.MouseButton1Click:Connect(function()
		if selected and byUid[selected] then
			actionRemote:FireServer("Lock", selected)
		end
	end)
	sellBtn.MouseButton1Click:Connect(function()
		local item = selected and byUid[selected]
		if not item or item.Locked then
			return
		end
		local def = Equipment.ById[item.Id]
		if state.Equipped[def.Slot] == item.Uid then
			return
		end
		if sellArmed == item.Uid then
			sellArmed = nil
			actionRemote:FireServer("Sell", item.Uid)
		else
			sellArmed = item.Uid
			local mine = item.Uid
			task.delay(3, function()
				if sellArmed == mine then
					sellArmed = nil
					EquipmentUI._refresh()
				end
			end)
			EquipmentUI._refresh()
		end
	end)

	toggle.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)
	close.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	dataRemote.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then
			return
		end
		state = {
			Items = data.Items or {},
			Equipped = data.Equipped or {},
			Owned = data.Owned or {},
			Bonus = data.Bonus or {},
			Stones = data.Stones or 0,
		}
		EquipmentUI._refresh()
	end)
	-- Effects: upgrade = quick pop, evolve = big gold banner (ordinary vs rare presentation)
	local fxToken = 0
	fxRemote.OnClientEvent:Connect(function(kind, uid, lv)
		local evolve = kind == "Evolve"
		fxToken += 1
		local mine = fxToken
		banner.Text = evolve and "EVOLVED!" or `UPGRADED!  Lv {lv}`
		banner.TextColor3 = evolve and GOLD or GREEN
		banner.TextSize = evolve and 30 or 20
		banner.Visible = true
		bannerScale.Scale = 0.5
		TweenService:Create(bannerScale, TweenInfo.new(evolve and 0.5 or 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if evolve then
			detail.BackgroundColor3 = Color3.fromRGB(90, 70, 40)
			TweenService:Create(detail, TweenInfo.new(1.2), { BackgroundColor3 = ROW }):Play()
		end
		task.delay(evolve and 2.5 or 1.2, function()
			if fxToken == mine then
				banner.Visible = false
			end
		end)
	end)

	for _, name in { "PlayerLevel", "PlayerClaimed" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			EquipmentUI._refresh()
		end)
	end

	EquipmentUI._refresh()
	requestRemote:FireServer()
end

return EquipmentUI
