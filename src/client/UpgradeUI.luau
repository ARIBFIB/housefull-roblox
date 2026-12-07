--!nonstrict
-- UpgradeUI (change8): "Upgrades" panel, ab UIKit design system se. Sab numbers server se / shared table se aate hain.
-- Har row: naam + level, kya milega, progress bar, aur CostButton (kharcha, balance, aur na ho paye to wajah).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local UIKit = require(script.Parent.UIKit)

local UpgradeUI = {}

local ROW_HEIGHT = 92
local GAP = Theme.Space.S
local PANEL_WIDTH = 420

function UpgradeUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("UpgradeState")
	local buyRemote = remotes:WaitForChild("UpgradeBuy")
	local requestRemote = remotes:WaitForChild("UpgradeRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullUpgrades"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "UpgradesToggle", Text = "Upgrades", Variant = "Upgrade" })

	local panelHeight = 64 + #Upgrades.List * (ROW_HEIGHT + GAP) + GAP
	local panel, content = UIKit.Panel(gui, {
		Name = "UpgradePanel",
		Title = "Upgrades",
		Size = UDim2.fromOffset(PANEL_WIDTH, panelHeight),
	})

	local coinsLabel = UIKit.Text(panel, "Coins: 0", "Currency", Theme.Colors.Accent)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.Position = UDim2.new(1, -60, 0, 14)
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Size = UDim2.fromOffset(150, 24)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 1)
	list.ScrollBarThickness = 4
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local levels = {}
	local lastLevels = nil
	local rows = {}

	for i, def in Upgrades.List do
		local card = UIKit.Card(list, { Name = "Row_" .. def.Id, Height = ROW_HEIGHT, LayoutOrder = i })

		local name = UIKit.Text(card, def.Name, "Item")
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -118, 0, 22)

		local desc = UIKit.Text(card, def.Desc, "Desc", Theme.Colors.Muted)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(1, -118, 0, 16)

		local effect = UIKit.Text(card, "", "Sub", Theme.Colors.Success)
		effect.Position = UDim2.fromOffset(12, 46)
		effect.Size = UDim2.new(1, -118, 0, 18)

		local bar = UIKit.ProgressBar(card, { Height = 8 })
		bar.Frame.Position = UDim2.fromOffset(12, 72)
		bar.Frame.Size = UDim2.new(1, -118, 0, 8)

		local buy = UIKit.CostButton(card, {
			Name = "Buy",
			Label = "Buy",
			Variant = "Upgrade",
			Currency = "coins",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(86, 56),
			OnClick = function()
				buyRemote:FireServer(def.Id)
			end,
		})

		rows[def.Id] = { card = card, name = name, effect = effect, bar = bar, buy = buy }
	end

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	local function refresh()
		local coins = currentCoins()
		coinsLabel.Text = `Coins: {coins}`
		for _, def in Upgrades.List do
			local r = rows[def.Id]
			local level = levels[def.Id] or 0
			r.name.Text = `{def.Name}  (Level {level}/{def.Max})`
			r.bar.Set(level, def.Max, "")
			if level >= def.Max then
				r.effect.Text = `Now: {Upgrades.Text(def.Id, level)}  (MAX)`
				UIKit.UpdateCost(r.buy, 0, coins, true)
			else
				r.effect.Text = `{Upgrades.Text(def.Id, level)}  >>  {Upgrades.Text(def.Id, level + 1)}`
				UIKit.UpdateCost(r.buy, Upgrades.Cost(def.Id, level), coins, false)
			end
		end
	end

	local function flash(id)
		local r = rows[id]
		if not r then
			return
		end
		r.card.BackgroundColor3 = Theme.Colors.Success
		UIKit.Tween(r.card, { BackgroundColor3 = Theme.Colors.SurfaceAlt }, 0.6)
	end

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" or type(state.Levels) ~= "table" then
			return
		end
		levels = state.Levels
		if lastLevels then
			for _, def in Upgrades.List do
				if (levels[def.Id] or 0) > (lastLevels[def.Id] or 0) then
					flash(def.Id)
				end
			end
		end
		lastLevels = table.clone(levels)
		refresh()
	end)

	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(refresh)
		refresh()
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)

	refresh()
	requestRemote:FireServer()
end

return UpgradeUI
