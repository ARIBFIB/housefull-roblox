--!nonstrict
-- DataService: loads and saves per-player data, keeps leaderstats in sync.
-- Works in Studio even if DataStore access is off (falls back to defaults, no saving).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStore unavailable: " .. tostring(result))
	end
end

local cache = {} -- [Player] = data table (only exists once data is ready)
local loaded = {} -- [Player] = true when real data was loaded (safe to save)
local loadedCallbacks = {}

local function defaultData()
	return {
		Coins = Config.StartingCoins,
		Inventory = {}, -- [furnitureId] = count (owned, not placed)
		Placed = {}, -- array of { Id, X, Z, Rot } relative to plot floor center
	}
end

local function reconcile(data)
	for key, value in defaultData() do
		if data[key] == nil then
			data[key] = value
		end
	end
	return data
end

local function keyFor(player: Player)
	return "Player_" .. player.UserId
end

local function loadData(player: Player)
	if not store then
		return defaultData(), false
	end
	for attempt = 1, Config.SaveRetries do
		local ok, result = pcall(function()
			return store:GetAsync(keyFor(player))
		end)
		if ok then
			return reconcile(result or {}), true
		end
		warn(`[DataService] Load failed for {player.Name} (try {attempt}): {result}`)
		task.wait(2)
	end
	return defaultData(), false
end

function DataService.Save(player: Player)
	local data = cache[player]
	if not store or not data or not loaded[player] then
		return false
	end
	for attempt = 1, Config.SaveRetries do
		local ok, err = pcall(function()
			store:SetAsync(keyFor(player), data)
		end)
		if ok then
			return true
		end
		warn(`[DataService] Save failed for {player.Name} (try {attempt}): {err}`)
		task.wait(2)
	end
	return false
end

local function updateLeaderstats(player: Player)
	local data = cache[player]
	local stats = player:FindFirstChild("leaderstats")
	if not data or not stats then
		return
	end
	local coins = stats:FindFirstChild("Coins")
	if coins then
		coins.Value = data.Coins
	end
end

function DataService.GetData(player: Player)
	return cache[player]
end

-- Calls fn(player) whenever a player's data becomes ready (and for players already ready).
function DataService.OnLoaded(fn)
	table.insert(loadedCallbacks, fn)
	for player in cache do
		task.spawn(fn, player)
	end
end

function DataService.GetCoins(player: Player): number
	local data = cache[player]
	return data and data.Coins or 0
end

function DataService.AddCoins(player: Player, amount: number)
	local data = cache[player]
	if not data then
		return
	end
	data.Coins = math.max(0, data.Coins + amount)
	updateLeaderstats(player)
end

function DataService.TrySpend(player: Player, amount: number): boolean
	local data = cache[player]
	if not data or data.Coins < amount then
		return false
	end
	data.Coins -= amount
	updateLeaderstats(player)
	return true
end

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = 0
	coins.Parent = leaderstats

	local data, ok = loadData(player)
	if not player.Parent then
		return -- left while loading
	end
	cache[player] = data
	loaded[player] = ok
	updateLeaderstats(player)

	for _, fn in loadedCallbacks do
		task.spawn(fn, player)
	end
end

local function onPlayerRemoving(player: Player)
	DataService.Save(player)
	cache[player] = nil
	loaded[player] = nil
end

function DataService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Autosave
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for _, player in Players:GetPlayers() do
				task.spawn(DataService.Save, player)
			end
		end
	end)

	-- Save everyone when the server shuts down
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(DataService.Save, player)
		end
		task.wait(3)
	end)
end

return DataService