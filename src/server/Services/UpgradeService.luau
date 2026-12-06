--!nonstrict
-- UpgradeService (change21): upgrades kharidna, speed lagana, coin magnet, coin bonus.
-- Data: data.Upgrades = { Speed, Magnet, Jar, Bonus }. Client kabhi level/cost nahi bhejta, sirf upgrade ka naam.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local UnlockService = require(script.Parent.UnlockService)

local UpgradeService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Upgrades) ~= "table" then
		data.Upgrades = {}
	end
	for _, def in Upgrades.List do
		local value = tonumber(data.Upgrades[def.Id]) or 0
		data.Upgrades[def.Id] = math.clamp(math.floor(value), 0, def.Max)
	end
	return data.Upgrades
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.4 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function notify(player: Player, text: string)
	if remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function push(player: Player)
	local rec = record(player)
	if not rec then
		return
	end
	local levels = {}
	for _, def in Upgrades.List do
		levels[def.Id] = rec[def.Id]
	end
	remotes.UpgradeState:FireClient(player, { Levels = levels })
end

local function applySpeed(player: Player)
	local rec = record(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if rec and humanoid then
		humanoid.WalkSpeed = Upgrades.Value("Speed", rec.Speed)
	end
end

local function onBuy(player: Player, id)
	if type(id) ~= "string" or tooFast(player) then
		return
	end
	if not UnlockService.IsUnlocked(player, "Upgrades") then
		notify(player, "Upgrades can't be used yet. Keep playing to unlock it!")
		return
	end
	local def = Upgrades.ById[id]
	local rec = record(player)
	if not def or not rec then
		return
	end
	local level = rec[id]
	if level >= def.Max then
		notify(player, `{def.Name} is already at the max level!`)
		push(player)
		return
	end
	local cost = Upgrades.Cost(id, level)
	if not DataService.TrySpend(player, cost) then
		local missing = cost - DataService.GetCoins(player)
		notify(player, `You need {missing} more coins for {def.Name}.`)
		return
	end
	rec[id] = level + 1
	if id == "Speed" then
		applySpeed(player)
	end
	notify(player, `{def.Name} upgraded to level {level + 1}!`)
	push(player)
	task.spawn(DataService.Save, player) -- turant save, crash par coins na jayein
end

-- Coin Magnet: paas ke coins ko player ki jagah le aao (CoinService ka Touched unhe collect kar leta hai)
local function magnetLoop()
	while true do
		task.wait(0.4)
		local coins = workspace:FindFirstChild("Coins")
		if coins then
			for _, player in Players:GetPlayers() do
				local data = DataService.GetData(player)
				local level = data and type(data.Upgrades) == "table" and tonumber(data.Upgrades.Magnet) or 0
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if level > 0 and root then
					local radius = Upgrades.Value("Magnet", level)
					for _, coin in coins:GetChildren() do
						if coin:IsA("BasePart") and (coin.Position - root.Position).Magnitude <= radius then
							coin.Position = root.Position
						end
					end
				end
			end
		end
	end
end

function UpgradeService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "UpgradeState", "UpgradeBuy", "UpgradeRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.UpgradeBuy.OnServerEvent:Connect(onBuy)
	remotes.UpgradeRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	-- Lucky Coins: multiplier me ADD hota hai (x1 + passes + boost + pet + upgrade)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local value = baseMultiplier(player)
		local data = DataService.GetData(player)
		local level = data and type(data.Upgrades) == "table" and tonumber(data.Upgrades.Bonus) or 0
		return value + Upgrades.Value("Bonus", math.clamp(level, 0, Upgrades.ById.Bonus.Max))
	end

	DataService.OnLoaded(function(player)
		local function onCharacter(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			local rec = record(player)
			if humanoid and rec then
				humanoid.WalkSpeed = Upgrades.Value("Speed", rec.Speed)
			end
		end
		if player.Character then
			task.spawn(onCharacter, player.Character)
		end
		player.CharacterAdded:Connect(onCharacter)
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)

	task.spawn(magnetLoop)
end

return UpgradeService