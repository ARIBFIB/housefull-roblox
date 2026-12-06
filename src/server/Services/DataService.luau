--!nonstrict
-- DataService: loads and saves per-player data, keeps leaderstats and replicated attributes in sync.
-- Works in Studio even if DataStore access is off (falls back to defaults, no saving).
-- Economy v2: Coins (earned, multiplied) + Gems (premium) + boost timer + purchase receipts.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Monetization = require(ReplicatedStorage.Shared.Monetization)

local DataService = {}

local MAX_RECEIPTS = 100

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
local multiplierProvider = function(_player)
	return 1
end

local function defaultData()
	return {
		Coins = Config.StartingCoins,
		Gems = 0, -- premium currency
		BoostUntil = 0, -- os.time() when the coin boost ends
		Receipts = {}, -- last developer-product purchase ids (prevents double grants)
		HouseLevel = 1, -- house upgrade tier (see Progression.luau)
		Rebirths = 0, -- times moved to a new neighborhood (permanent coin bonus)
		JarCoins = 0, -- passive income waiting in the Income Jar
		LastSeen = 0, -- os.time() of the last income tick (offline earnings)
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

-- Pushes coins to leaderstats and gems / boost timer to attributes (the client UI reads those).
local function updateLeaderstats(player: Player)
	local data = cache[player]
	if not data then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local coins = stats:FindFirstChild("Coins")
		if coins then
			coins.Value = data.Coins
		end
	end
	player:SetAttribute("Gems", data.Gems)
	player:SetAttribute("BoostUntil", data.BoostUntil)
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

-- MonetizationService registers the function that returns the coin multiplier for a player.
function DataService.SetMultiplierProvider(fn)
	multiplierProvider = fn
end

function DataService.GetMultiplier(player: Player): number
	local ok, value = pcall(multiplierProvider, player)
	if ok and type(value) == "number" and value >= 1 then
		return value
	end
	return 1
end

function DataService.GetCoins(player: Player): number
	local data = cache[player]
	return data and data.Coins or 0
end

-- Adds coins. Earned coins are multiplied; pass raw = true for purchased coins / refunds.
-- Returns how many coins were really added (so popups can show the boosted amount).
function DataService.AddCoins(player: Player, amount: number, raw: boolean?): number
	local data = cache[player]
	if not data then
		return 0
	end
	local gained = amount
	if amount > 0 and not raw then
		gained = math.max(1, math.floor(amount * DataService.GetMultiplier(player) + 0.5))
	end
	data.Coins = math.max(0, data.Coins + gained)
	updateLeaderstats(player)
	return gained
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

function DataService.GetGems(player: Player): number
	local data = cache[player]
	return data and data.Gems or 0
end

function DataService.AddGems(player: Player, amount: number)
	local data = cache[player]
	if not data then
		return
	end
	data.Gems = math.max(0, data.Gems + math.floor(amount))
	updateLeaderstats(player)
end

function DataService.TrySpendGems(player: Player, amount: number): boolean
	local data = cache[player]
	if not data or data.Gems < amount then
		return false
	end
	data.Gems -= amount
	updateLeaderstats(player)
	return true
end

-- Extends the coin boost. Time stacks, capped by Monetization.MaxBoostMinutes.
function DataService.AddBoostSeconds(player: Player, seconds: number)
	local data = cache[player]
	if not data then
		return
	end
	local now = os.time()
	local start = math.max(data.BoostUntil, now)
	data.BoostUntil = math.min(start + seconds, now + Monetization.MaxBoostMinutes * 60)
	updateLeaderstats(player)
end

function DataService.HasReceipt(player: Player, id: string): boolean
	local data = cache[player]
	return data ~= nil and table.find(data.Receipts, id) ~= nil
end

function DataService.AddReceipt(player: Player, id: string)
	local data = cache[player]
	if not data then
		return
	end
	table.insert(data.Receipts, id)
	while #data.Receipts > MAX_RECEIPTS do
		table.remove(data.Receipts, 1)
	end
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
