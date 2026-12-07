--!nonstrict
-- IncomeService: placed furniture earns coins over time into an Income Jar on your plot.
-- Hold E at the jar to collect. Offline earnings fill the jar while you are away.
-- Collecting goes through DataService.AddCoins, so the coin multiplier (passes, boost, Premium, rebirths) applies.
-- House level (Progression.luau) raises the furniture income and the jar size.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Income = require(ReplicatedStorage.Shared.Income)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Skills = require(ReplicatedStorage.Shared.Skills)

local IncomeService = {}

local DataService
local PlotService
local remotes = {}
local jars = {} -- [Player] = { Model, Body, Label }
local lastAuto = {} -- [Player] = os.clock()

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

-- Coins per second from all placed furniture, boosted by the house level.
local function computeRate(data): number
	local rate = 0
	for _, entry in data.Placed do
		rate += Income.PerSecond[entry.Id] or 0
	end
	return rate * Progression.LevelDef(data.HouseLevel).IncomeMult * (1 + Equipment.Bonus(data, "IncomeMult") + Skills.Bonus(data, "IncomeMult"))
end

-- How many coins the jar can hold.
local function jarCap(data, rate: number): number
	return rate * (Progression.LevelDef(data.HouseLevel).JarHours + 0.5 * ((type(data.Upgrades) == "table" and tonumber(data.Upgrades.Jar)) or 0)) * 3600 * (1 + Equipment.Bonus(data, "JarSize") + Skills.Bonus(data, "JarSize"))
end

-- Moves the jar contents into the wallet. Returns coins gained (after the multiplier).
local function collect(player: Player, auto: boolean): number
	local data = DataService.GetData(player)
	if not data then
		return 0
	end
	local amount = math.floor(data.JarCoins)
	if amount < 1 then
		if not auto then
			notify(player, "The jar is empty. Place more furniture to earn more!")
		end
		return 0
	end
	data.JarCoins -= amount
	local gained = DataService.AddCoins(player, amount)
	local jar = jars[player]
	if not auto and jar then
		remotes.CoinCollected:FireClient(player, gained, jar.Body.Position)
	end
	return gained
end

local function buildJar(plot: Model, player: Player)
	local floor = plot:FindFirstChild("Floor")
	if not floor then
		return nil
	end
	local top = floor.Position.Y + floor.Size.Y / 2
	local center = Vector3.new(floor.Position.X - 19, top, floor.Position.Z + 19)

	local model = Instance.new("Model")
	model.Name = "IncomeJar"

	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Size = Vector3.new(3.4, 0.6, 3.4)
	base.Position = center + Vector3.new(0, 0.3, 0)
	base.Color = Color3.fromRGB(120, 85, 55)
	base.Material = Enum.Material.Wood
	base.Parent = model

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Anchored = true
	body.Size = Vector3.new(4, 4, 4)
	body.Position = center + Vector3.new(0, 2.6, 0)
	body.Color = Color3.fromRGB(255, 200, 40)
	body.Material = Enum.Material.Neon
	body.Parent = model

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 80)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.MaxDistance = 70
	gui.Parent = body

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(255, 215, 80)
	label.TextStrokeTransparency = 0.4
	label.Text = "Income Jar"
	label.Parent = gui

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Collect"
	prompt.ObjectText = "Income Jar"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(who)
		if who ~= player then
			notify(who, "That is not your jar.")
			return
		end
		collect(player, false)
	end)

	model.PrimaryPart = body
	model.Parent = plot
	return { Model = model, Body = body, Label = label }
end

-- Coins the house earned while the player was away go into the jar (never above its capacity).
local function applyOffline(player: Player, data)
	if data.LastSeen <= 0 then
		return
	end
	local rate = computeRate(data)
	if rate <= 0 then
		return
	end
	local elapsed = math.clamp(os.time() - data.LastSeen, 0, Income.OfflineMaxSeconds)
	local cap = jarCap(data, rate)
	local add = math.max(0, math.min(rate * elapsed * Income.OfflineFraction, cap - data.JarCoins))
	data.JarCoins += add
	if add >= 1 then
		task.delay(4, function()
			if player.Parent then
				notify(player, `Welcome back! Your house earned {math.floor(add)} coins while you were away. Collect them at your Income Jar.`)
			end
		end)
	end
end

local function tickPlayer(player: Player, dt: number)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local rate = computeRate(data)
	local cap = jarCap(data, rate)
	if data.JarCoins < cap then
		data.JarCoins = math.min(cap, data.JarCoins + rate * dt)
	end
	data.LastSeen = os.time()
	player:SetAttribute("IncomeRate", rate)

	local jar = jars[player]
	if jar then
		jar.Label.Text = string.format("Income Jar\n%d / %d\n+%.2f coins/s", math.floor(data.JarCoins), math.floor(cap), rate)
	end

	if player:GetAttribute("Owns_AutoCollect") then
		local now = os.clock()
		if now - (lastAuto[player] or 0) >= Income.AutoCollectEvery then
			lastAuto[player] = now
			collect(player, true)
		end
	end
end

local function setupPlayer(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	applyOffline(player, data)
	data.LastSeen = os.time()

	local plot
	for _ = 1, 50 do
		plot = PlotService.GetPlot(player)
		if plot or not player.Parent then
			break
		end
		task.wait(0.1)
	end
	if not plot or not player.Parent then
		return
	end
	if jars[player] then
		jars[player].Model:Destroy()
	end
	jars[player] = buildJar(plot, player)
end

function IncomeService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService

	local folder = ReplicatedStorage:WaitForChild("Remotes")
	remotes.Notify = folder:WaitForChild("Notify")
	remotes.CoinCollected = folder:WaitForChild("CoinCollected")

	DataService.OnLoaded(setupPlayer)

	Players.PlayerRemoving:Connect(function(player)
		local jar = jars[player]
		if jar then
			jar.Model:Destroy()
		end
		jars[player] = nil
		lastAuto[player] = nil
	end)

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			local dt = math.min(now - last, 5)
			last = now
			for _, player in Players:GetPlayers() do
				tickPlayer(player, dt)
			end
		end
	end)
end

return IncomeService
