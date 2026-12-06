--!nonstrict
-- UpgradeUI (change21): "Upgrades" panel. Sab numbers server se / shared table se aate hain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local UpgradeUI = {}

local ROW_HEIGHT = 92

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Theme.Font.Bold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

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

	-- MenuBar is button ko apni bar me le jayega
	local toggle = Instance.new("TextButton")
	toggle.Text = "Upgrades"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.BackgroundColor3 = Color3.fromRGB(255, 140, 200)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "UpgradePanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, 64 + #Upgrades.List * (ROW_HEIGHT + 8) + 8)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Upgrades", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.5, 0, 0, 30)

	local coinsLabel = label(panel, "Coins: 0", 16, Theme.Colors.Accent)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.Position = UDim2.new(1, -60, 0, 14)
	coinsLabel.Size = UDim2.new(0.4, 0, 0, 24)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.Text = "X"
	close.Font = Theme.Font.Bold
	close.TextSize = 16
	close.TextColor3 = Color3.fromRGB(20, 20, 20)
	close.BackgroundColor3 = Theme.Colors.Bad
	close.Parent = panel
	corner(close, 8)

	local levels = {}
	local lastLevels = nil
	local rows = {}

	for i, def in Upgrades.List do
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(12, 54 + (i - 1) * (ROW_HEIGHT + 8))
		row.Size = UDim2.new(1, -24, 0, ROW_HEIGHT)
		row.BackgroundColor3 = Theme.Colors.PanelAlt
		row.Parent = panel
		corner(row, 10)

		local name = label(row, def.Name, 17, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -110, 0, 22)

		local desc = label(row, def.Desc, 12, Theme.Colors.Muted, Theme.Font.Regular)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(1, -110, 0, 16)

		local effect = label(row, "", 13, Theme.Colors.Good)
		effect.Position = UDim2.fromOffset(12, 46)
		effect.Size = UDim2.new(1, -110, 0, 18)

		local barBack = Instance.new("Frame")
		barBack.Position = UDim2.fromOffset(12, 72)
		barBack.Size = UDim2.new(1, -118, 0, 8)
		barBack.BackgroundColor3 = Theme.Colors.Panel
		barBack.Parent = row
		corner(barBack, 4)

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = Theme.Colors.Accent
		barFill.Parent = barBack
		corner(barFill, 4)

		local buy = Instance.new("TextButton")
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.new(1, -10, 0.5, 0)
		buy.Size = UDim2.fromOffset(86, 56)
		buy.Font = Theme.Font.Bold
		buy.TextSize = 14
		buy.TextColor3 = Color3.fromRGB(20, 20, 20)
		buy.Parent = row
		corner(buy, 8)

		buy.Activated:Connect(function()
			buyRemote:FireServer(def.Id)
		end)

		rows[def.Id] = { row = row, name = name, effect = effect, barFill = barFill, buy = buy }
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
			TweenService:Create(r.barFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(level / def.Max, 1) }):Play()
			if level >= def.Max then
				r.effect.Text = `Now: {Upgrades.Text(def.Id, level)}  (MAX)`
				r.buy.Text = "MAX"
				r.buy.BackgroundColor3 = Theme.Colors.Neutral
			else
				r.effect.Text = `{Upgrades.Text(def.Id, level)}  >>  {Upgrades.Text(def.Id, level + 1)}`
				local cost = Upgrades.Cost(def.Id, level)
				if coins >= cost then
					r.buy.Text = `Buy\n{cost}`
					r.buy.BackgroundColor3 = Theme.Colors.Good
				else
					r.buy.Text = `Need\n{cost}`
					r.buy.BackgroundColor3 = Theme.Colors.Bad
				end
			end
		end
	end

	local function flash(id)
		local r = rows[id]
		if not r then
			return
		end
		r.row.BackgroundColor3 = Theme.Colors.Good
		TweenService:Create(r.row, TweenInfo.new(0.6), { BackgroundColor3 = Theme.Colors.PanelAlt }):Play()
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
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	refresh()
	requestRemote:FireServer()
end

return UpgradeUI