--!nonstrict
-- HudPanel (change23): neeche right me hamesha dikhne wala progress panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Progression = require(ReplicatedStorage.Shared.Progression)

local HudPanel = {}

local function formatNumber(n: number): string
	local text = tostring(math.floor(n))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if string.sub(formatted, 1, 1) == "," then
		formatted = string.sub(formatted, 2)
	end
	return formatted
end

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
end

local function label(parent, size, color, y, height)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.Font.Bold
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, height)
	l.Text = ""
	l.Parent = parent
	return l
end

-- Number jo ginti ki tarah chadhta hai + badhne par chhota "pop"
local function makeCounter(textLabel, prefix)
	local value = Instance.new("NumberValue")
	local scale = Instance.new("UIScale")
	scale.Parent = textLabel
	local first = true
	local last = 0

	value.Changed:Connect(function(v)
		textLabel.Text = prefix .. formatNumber(v + 0.5)
	end)

	return function(target: number)
		if first then
			first = false
			last = target
			value.Value = target
			return
		end
		if target == last then
			return
		end
		if target > last then
			scale.Scale = 1.12
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		last = target
		TweenService:Create(value, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Value = target }):Play()
	end
end

function HudPanel.Init()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullHudPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "HudPanel"
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, -12, 1, -12)
	panel.Size = UDim2.fromOffset(230, 150)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.BackgroundTransparency = 0.1
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local coinsLabel = label(panel, 22, Theme.Colors.Accent, 8, 28)
	coinsLabel.Font = Theme.Font.Black
	local gemsLabel = label(panel, 17, Color3.fromRGB(120, 220, 255), 38, 22)
	local multLabel = label(panel, 14, Theme.Colors.Accent, 60, 18)
	local boostLabel = label(panel, 13, Theme.Colors.Good, 78, 18)
	local houseLabel = label(panel, 13, Theme.Colors.Muted, 98, 18)
	local goalLabel = label(panel, 13, Theme.Colors.Text, 116, 18)

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.new(0, 12, 0, 136)
	barBack.Size = UDim2.new(1, -24, 0, 6)
	barBack.BackgroundColor3 = Theme.Colors.PanelAlt
	barBack.BorderSizePixel = 0
	barBack.Parent = panel
	corner(barBack, 3)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Theme.Colors.Accent
	barFill.BorderSizePixel = 0
	barFill.Parent = barBack
	corner(barFill, 3)

	-- Phone par thoda chhota
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local camera = workspace.CurrentCamera
	local function fit()
		scale.Scale = if camera.ViewportSize.X < 700 then 0.85 else 1
	end
	fit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local setCoins = makeCounter(coinsLabel, "Coins: ")
	local setGems = makeCounter(gemsLabel, "Gems: ")

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	local function refreshBoost()
		local remaining = math.floor((player:GetAttribute("BoostUntil") or 0) - os.time())
		if remaining > 0 then
			boostLabel.Text = string.format("Boost: %d:%02d left", math.floor(remaining / 60), remaining % 60)
		else
			boostLabel.Text = ""
		end
	end

	local function refresh()
		local coins = currentCoins()
		setCoins(coins)
		setGems(player:GetAttribute("Gems") or 0)

		local multiplier = player:GetAttribute("TotalMultiplier") or player:GetAttribute("CoinMultiplier") or 1
		multLabel.Text = string.format("Coin bonus: x%g", multiplier)

		local level = Progression.ClampLevel(player:GetAttribute("HouseLevel") or 1)
		local rebirths = player:GetAttribute("Rebirths") or 0
		houseLabel.Text = `House Lv {level}  -  Rebirths {rebirths}`

		-- Agla maqsad
		local nextDef = Progression.Levels[level + 1]
		local cost
		if nextDef then
			cost = nextDef.Cost
			goalLabel.Text = `Next: House Lv {level + 1}  {formatNumber(math.min(coins, cost))}/{formatNumber(cost)}`
		else
			cost = Progression.RebirthCost(rebirths)
			goalLabel.Text = `Next: Rebirth  {formatNumber(math.min(coins, cost))}/{formatNumber(cost)}`
		end
		local fraction = if cost > 0 then math.clamp(coins / cost, 0, 1) else 1
		TweenService:Create(barFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(fraction, 1) }):Play()
		barFill.BackgroundColor3 = if fraction >= 1 then Theme.Colors.Good else Theme.Colors.Accent
	end

	for _, name in { "Gems", "TotalMultiplier", "CoinMultiplier", "HouseLevel", "Rebirths" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal("BoostUntil"):Connect(refreshBoost)

	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(refresh)
		refresh()
	end)

	refresh()
	refreshBoost()
	task.spawn(function()
		while gui.Parent do
			refreshBoost()
			task.wait(1)
		end
	end)
end

return HudPanel