--!nonstrict
-- DataService: loads and saves per-player data, keeps leaderstats and replicated attributes in sync.
-- Works in Studio even if DataStore access is off (falls back to defaults, no saving).
-- Economy v2: Coins (earned, multiplied) + Gems (premium) + boost timer + purchase receipts.
-- change24: SESSION LOCK (ek player = ek server), SAVE QUEUE (ek ek karke, min gap), safer number guards.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Monetization = require(ReplicatedStorage.Shared.Monetization)

local DataService = {}

local MAX_RECEIPTS = 100
local LOCK_TIMEOUT = 90 -- sec: is se purana lock "mara hua" maana jata hai (crash ke baad)
local LOAD_ATTEMPTS = 10 -- lock mile to 5 sec ke gap se (~45 sec)
local LOCK_RETRY_WAIT = 5
local MIN_SAVE_GAP = 6 -- sec, Roblox ki per-key write limit ke liye
local SHUTDOWN_WAIT = 25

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

-- Save queue state
local saving = {} -- [Player] = true jab tak ek save chal rahi ho
local lastStart = {} -- [Player] = os.clock() jab akhri save shuru hui
local lastOk = {} -- [Player] = akhri save kamyab thi ya nahi
local lastWrite = {} -- [Player] = os.clock() akhri write attempt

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

-- Kya ye record kisi DOOSRE server ke taaza lock me hai?
local function lockedByOther(record): boolean
	return type(record) == "table"
		and record.SessionJobId ~= nil
		and record.SessionJobId ~= game.JobId
		and os.time() - (tonumber(record.SessionTime) or 0) < LOCK_TIMEOUT
end

local function badNumber(n): boolean
	return type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge
end

-- Returns data, ok, lockedOut
local function loadData(player: Player)
	if not store then
		return defaultData(), false, false
	end
	local lockedOut = false
	for attempt = 1, LOAD_ATTEMPTS do
		local blocked = false
		local ok, result = pcall(function()
			return store:UpdateAsync(keyFor(player), function(old)
				if old ~= nil and type(old) ~= "table" then
					old = {}
				end
				old = old or {}
				if lockedByOther(old) then
					blocked = true
					return nil -- cancel: kuch likhna nahi
				end
				blocked = false
				old.SessionJobId = game.JobId
				old.SessionTime = os.time()
				return old
			end)
		end)
		if ok and blocked then
			lockedOut = true
			warn(`[DataService] {player.Name}: data dusre server par locked (try {attempt}/{LOAD_ATTEMPTS})`)
			task.wait(LOCK_RETRY_WAIT)
		elseif ok and type(result) == "table" then
			return reconcile(result), true, false
		else
			lockedOut = false
			warn(`[DataService] Load failed for {player.Name} (try {attempt}): {result}`)
			if attempt >= Config.SaveRetries then
				break
			end
			task.wait(2)
		end
		if not player.Parent then
			break
		end
	end
	if lockedOut then
		return nil, false, true
	end
	return defaultData(), false, false
end

-- releaseLock = true: player ja raha hai / server band ho raha hai
function DataService.Save(player: Player, releaseLock: boolean?)
	if not store or not cache[player] or not loaded[player] then
		return false
	end
	local called = os.clock()

	-- Apni baari ka intezaar (ek player ki ek hi save ek waqt me)
	local waited = 0
	while saving[player] do
		task.wait(0.1)
		waited += 0.1
		if waited > 30 then
			return false
		end
	end
	local data = cache[player]
	if not data or not loaded[player] then
		return false
	end

	-- Jo save hamare call ke BAAD shuru hui wo hamara data bhi le gayi: dobara likhne ki zaroorat nahi
	if not releaseLock and lastOk[player] and lastStart[player] and lastStart[player] >= called then
		return true
	end

	saving[player] = true
	local success = false

	-- Per-key write gap
	local gap = MIN_SAVE_GAP - (os.clock() - (lastWrite[player] or -math.huge))
	if gap > 0 then
		task.wait(gap)
	end
	lastStart[player] = os.clock()

	local lostLock = false
	for attempt = 1, Config.SaveRetries do
		lastWrite[player] = os.clock()
		local ok, err = pcall(function()
			store:UpdateAsync(keyFor(player), function(old)
				if lockedByOther(old) then
					lostLock = true
					return nil -- kisi aur server ne data le liya: overwrite nahi karna
				end
				local out = table.clone(cache[player] or data)
				if releaseLock then
					out.SessionJobId = nil
					out.SessionTime = nil
				else
					out.SessionJobId = game.JobId
					out.SessionTime = os.time()
				end
				return out
			end)
		end)
		if ok then
			success = not lostLock
			break
		end
		warn(`[DataService] Save failed for {player.Name} (try {attempt}): {err}`)
		task.wait(2)
	end

	lastOk[player] = success
	saving[player] = nil

	if lostLock then
		warn(`[DataService] {player.Name}: lock kho gaya - save band, player ko kick kiya ja raha hai`)
		loaded[player] = false
		if player.Parent then
			player:Kick("Your game session ended on this server. Please rejoin.")
		end
	end
	return success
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
	if not data or badNumber(amount) then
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
	if not data or badNumber(amount) or amount < 0 or data.Coins < amount then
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
	if not data or badNumber(amount) then
		return
	end
	data.Gems = math.max(0, data.Gems + math.floor(amount))
	updateLeaderstats(player)
end

function DataService.TrySpendGems(player: Player, amount: number): boolean
	local data = cache[player]
	if not data or badNumber(amount) or amount < 0 or data.Gems < amount then
		return false
	end
	data.Gems -= amount
	updateLeaderstats(player)
	return true
end

-- Extends the coin boost. Time stacks, capped by Monetization.MaxBoostMinutes.
function DataService.AddBoostSeconds(player: Player, seconds: number)
	local data = cache[player]
	if not data or badNumber(seconds) then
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

	local data, ok, lockedOut = loadData(player)
	if not player.Parent then
		return -- left while loading
	end
	if lockedOut then
		player:Kick("Your progress is still being saved on another server. Please wait a minute and rejoin.")
		return
	end
	cache[player] = data
	loaded[player] = ok
	updateLeaderstats(player)

	for _, fn in loadedCallbacks do
		task.spawn(fn, player)
	end
end

local function onPlayerRemoving(player: Player)
	DataService.Save(player, true) -- save + lock release
	cache[player] = nil
	loaded[player] = nil
	saving[player] = nil
	lastStart[player] = nil
	lastOk[player] = nil
	lastWrite[player] = nil
end

function DataService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Autosave (sab ek saath nahi, thoda failake)
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for _, player in Players:GetPlayers() do
				task.spawn(DataService.Save, player)
				task.wait(0.2)
			end
		end
	end)

	-- Server band hone par sab ka parallel save + lock release
	game:BindToClose(function()
		local pending = 0
		for _, player in Players:GetPlayers() do
			pending += 1
			task.spawn(function()
				DataService.Save(player, true)
				pending -= 1
			end)
		end
		local waited = 0
		while pending > 0 and waited < SHUTDOWN_WAIT do
			task.wait(0.25)
			waited += 0.25
		end
	end)
end

return DataService