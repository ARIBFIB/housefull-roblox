--!nonstrict
-- FacilityUI (change10): "Facilities" panel, ab UIKit design system se. Numbers server se; client sirf dikhata hai.
-- Collect All = Success. Har facility: stored bar (bhar jaye to hara), Build / Upgrade (kharcha + wajah), Locked (kis house se khulta hai).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Facilities = require(ReplicatedStorage.Shared.Facilities)
local Progression = require(ReplicatedStorage.Shared.Progression)
local UIKit = require(script.Parent.UIKit)

local FacilityUI = {}

local ROW_HEIGHT = 112
local GAP = Theme.Space.S

local function fmt(n: number): string
	local s = tostring(math.floor(n or 0))
	local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (r:gsub("^,", ""))
end

local function rate(n: number): string
	if n >= 10 then
		return fmt(n)
	end
	return string.format("%.1f", n)
end

function FacilityUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("FacilityState")
	local requestRemote = remotes:WaitForChild("FacilityRequest")
	local actionRemote = remotes:WaitForChild("FacilityAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullFacilities"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "FacilitiesToggle", Text = "Facilities", Variant = "Primary" })

	-- Panel ki unchai screen ke hisaab se: lambi list scroll hoti hai
	local panelHeight = math.min(560, 118 + #Facilities.List * (ROW_HEIGHT + GAP))
	local panel, content = UIKit.Panel(gui, {
		Name = "FacilityPanel",
		Title = "Facilities",
		Size = UDim2.fromOffset(440, panelHeight),
	})

	local coinsLabel = UIKit.Text(panel, "Coins: 0", "Currency", Theme.Colors.Accent)
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Position = UDim2.new(1, -52, 0, 14)
	coinsLabel.Size = UDim2.fromOffset(150, 24)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local busyUntil = 0
	local collectBtn = UIKit.Button(content, {
		Name = "CollectAll",
		Text = "Collect All",
		Variant = "Success",
		Size = UDim2.new(1, 0, 0, 44),
		OnClick = function()
			if os.clock() < busyUntil then
				return
			end
			busyUntil = os.clock() + 0.4
			actionRemote:FireServer("Collect")
		end,
	})
	local collectKey = ""

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 44 + GAP)
	list.Size = UDim2.new(1, 0, 1, -(44 + GAP))
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows = {}
	for i, def in Facilities.List do
		local card = UIKit.Card(list, { Name = "Row_" .. def.Id, Height = ROW_HEIGHT, LayoutOrder = i })

		local name = UIKit.Text(card, def.Name, "Item")
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -118, 0, 22)

		local desc = UIKit.Text(card, def.Desc, "Desc", Theme.Colors.Muted)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(1, -118, 0, 16)

		local making = UIKit.Text(card, "", "Sub", Theme.Colors.Success)
		making.Position = UDim2.fromOffset(12, 46)
		making.Size = UDim2.new(1, -118, 0, 18)

		local note = UIKit.Text(card, "", "Desc", Theme.Colors.Muted)
		note.Position = UDim2.fromOffset(12, 64)
		note.Size = UDim2.new(1, -118, 0, 16)

		local bar = UIKit.ProgressBar(card, { Height = 8 })
		bar.Frame.Position = UDim2.fromOffset(12, 92)
		bar.Frame.Size = UDim2.new(1, -124, 0, 8)

		local buy = UIKit.Button(card, {
			Name = "Buy",
			Text = "Build",
			Variant = "Upgrade",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(92, 64),
			OnClick = function()
				actionRemote:FireServer("Upgrade", def.Id)
			end,
		})

		rows[def.Id] = { card = card, name = name, making = making, note = note, bar = bar, buy = buy, key = "" }
	end

	-- Buy button: UIKit ko sirf halat badalne par chhuo (render har second chalta hai, warna tween baar baar chalta)
	local function setBuy(r, key: string, text: string, enabled: boolean, reason: string?, locked: boolean?)
		if r.key == key then
			return
		end
		r.key = key
		if locked then
			UIKit.SetLocked(r.buy, reason)
			return
		end
		UIKit.SetLocked(r.buy, nil)
		r.buy.Text = text
		UIKit.SetEnabled(r.buy, enabled, reason)
	end

	local state = nil
	local receivedAt = 0

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	-- Server har ~4 sec bhejta hai; beech me yahan estimate (cap tak)
	local function estimate(item)
		local elapsed = math.max(0, os.clock() - receivedAt)
		return math.min(item.Cap, item.Stored + item.Rate * elapsed)
	end

	local function render()
		local coins = currentCoins()
		coinsLabel.Text = `Coins: {fmt(coins)}`
		if not state then
			return
		end
		local mult = player:GetAttribute("TotalMultiplier") or 1
		local totalStored = 0

		for _, item in state.List do
			local def = Facilities.ById[item.Id]
			local r = rows[item.Id]
			if def and r then
				local stored = estimate(item)
				totalStored += stored
				local lv = def.Levels[item.Level]
				local nextLv = def.Levels[item.Level + 1]

				if item.Level > 0 then
					r.name.Text = `{def.Name}: {lv.Name}  ({item.Level}/{Facilities.MaxLevel})`
					r.making.Text = `Makes +{rate(item.Rate * mult)} coins/s`
					r.note.Text = `Stored {fmt(stored * mult)} / {fmt(item.Cap * mult)}`
					if nextLv then
						r.note.Text = `{r.note.Text}   Next: {nextLv.Name}`
					end
				else
					r.name.Text = `{def.Name}  (not built)`
					r.making.Text = "Build it to start making coins."
					if item.Locked then
						r.note.Text = `Needs a {Progression.LevelDef(def.UnlockHouse).Name} first.`
					elseif nextLv then
						r.note.Text = `First: {nextLv.Name} (+{rate(nextLv.Rate * mult)}/s)`
					end
				end

				r.bar.Set(if item.Cap > 0 then stored else 0, math.max(1, item.Cap), "")

				if not nextLv then
					setBuy(r, "max", "MAX", false, "Already at max level")
				elseif item.Level == 0 and item.Locked then
					local house = Progression.LevelDef(def.UnlockHouse).Name
					setBuy(r, "locked", "Locked", false, `Needs a {house} first`, true)
				elseif coins >= nextLv.Cost then
					local verb = if item.Level == 0 then "Build" else "Upgrade"
					setBuy(r, "ok" .. verb .. nextLv.Cost, `{verb}\n{fmt(nextLv.Cost)}`, true, nil)
				else
					setBuy(r, "need" .. nextLv.Cost .. coins, `Need\n{fmt(nextLv.Cost)}`, false, `Need {fmt(nextLv.Cost - coins)} more coins (you have {fmt(coins)})`)
				end
			end
		end

		local shown = math.floor(totalStored * mult)
		local key = if shown >= 1 then "ready" else "empty"
		if shown >= 1 then
			collectBtn.Text = `Collect All  (about {fmt(shown)} coins)`
		else
			collectBtn.Text = "Nothing to collect yet"
		end
		if key ~= collectKey then
			collectKey = key
			UIKit.SetEnabled(collectBtn, shown >= 1, "Nothing stored yet - your buildings are still making coins")
		end
	end

	local function flash(id)
		local r = rows[id]
		if r then
			r.card.BackgroundColor3 = Theme.Colors.Success
			UIKit.Tween(r.card, { BackgroundColor3 = Theme.Colors.SurfaceAlt }, 0.6)
		end
	end

	local lastLevels = nil
	stateRemote.OnClientEvent:Connect(function(newState)
		if type(newState) ~= "table" or type(newState.List) ~= "table" then
			return
		end
		state = newState
		receivedAt = os.clock()
		local levels = {}
		for _, item in newState.List do
			levels[item.Id] = item.Level
			if lastLevels and item.Level > (lastLevels[item.Id] or 0) then
				flash(item.Id)
			end
		end
		lastLevels = levels
		render()
	end)

	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(render)
		render()
	end)

	-- Panel khula ho to har second bar/estimate update
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Visible then
				render()
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)

	render()
	requestRemote:FireServer()
end

return FacilityUI
