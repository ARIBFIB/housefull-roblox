<#
 change24.ps1 - Housefull : Module 16 - Stability (session lock, save queue, settings save, spam monitor)
 Project folder se run karo:
   .\change24.ps1

 Ye kya karta hai (koi backup nahi banta):
   1. src/server/Services/DataService.luau - DOBARA likhi gayi (saari purani functions waisi hi, API same):
        - SESSION LOCK: ek player ka data ek hi server par chalta hai (UpdateAsync). Dusre server ka lock
          taaza ho to load 5 sec ke gap se ~45 sec tak intezaar, phir friendly message ke saath Kick (progress safe).
        - SAVE QUEUE: ek player ki saves ek-ek karke, kam az kam 6 sec ke gap se (Roblox ki per-key limit);
          jaldi jaldi aati saves ek me mil jaati hain (coalesce). Return value pehle jaisi (true/false).
        - Player jaate waqt lock release; server band hone par sab ka parallel save (max 25 sec intezaar).
        - Guards: NaN/inf/negative amounts se coins ya gems kharab nahi ho sakte (TrySpend negative = false).
        - Coins aur Gems kabhi negative nahi hote (pehle bhi nahi hote the, ab AddGems/TrySpend bhi pakke).
   2. src/server/Services/StabilityService.luau - NAYA:
        - Settings (Sound/Music on-off) ab SAVE hoti hain aur rejoin par wapas aati hain.
        - Remote spam monitor: har RemoteEvent par per-player ginti. 10 sec me 150+ calls = warn log,
          1200+ = Kick. Last 50 events StabilityService.GetLog() me.
   3. src/client/SettingsSync.luau - NAYA: settings server se sync.
   4. SettingsUI me chhota patch (server state aane par ON/OFF text update), Main wiring, Config 0.24.0.

 Zaroori: DataService badalta hai, isliye pehle Studio me test karo, phir publish.
 Do baar run karna safe hai.
#>

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

foreach ($need in 'src/server/Services/DataService.luau','src/client/SettingsUI.luau','src/server/Services/HudService.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Pehle change18-23 chalao, aur script Housefull folder se chalao."
        return
    }
}

function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [System.IO.File]::WriteAllText($full, $Content.TrimStart("`r","`n").Replace("`r`n","`n"), $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

function Patch-ProjectFile([string]$RelPath, [scriptblock]$Transform) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $old = [System.IO.File]::ReadAllText($full).Replace("`r`n","`n")
    $new = & $Transform $old
    if ($new -ne $old) {
        [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
        Ok "Patched: $RelPath"
    } else {
        Info "Already up to date: $RelPath"
    }
}

# ---------------------------------------------------------------
# 1. DataService (rewrite, with safety check)
# ---------------------------------------------------------------
Info "Step 1/7: DataService (session lock + save queue)"

$dataPath = Join-Path $Root 'src/server/Services/DataService.luau'
$current = [System.IO.File]::ReadAllText($dataPath)

$dataService = @'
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
'@

if ($current.Contains('change24: SESSION LOCK')) {
    Info "DataService already up to date"
} elseif (-not ($current.Contains('function DataService.SetMultiplierProvider') -and $current.Contains('Receipts'))) {
    Warn "DataService.luau ka structure alag hai (kisi ne badla hai). Ise overwrite nahi kiya. Mujhe file bhejo, main patch banata hoon."
} else {
    Write-ProjectFile 'src/server/Services/DataService.luau' $dataService
}

# ---------------------------------------------------------------
# 2. StabilityService
# ---------------------------------------------------------------
Info "Step 2/7: StabilityService (settings save + remote monitor)"
$stability = @'
--!nonstrict
-- StabilityService (change24):
--   1. Settings (Sound / Music) ko player data me save karta hai (data.Settings).
--   2. Remote spam monitor: har RemoteEvent par per-player ginti. Warn log + extreme par Kick.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StabilityService = {}

local WINDOW = 10 -- seconds
local WARN_LIMIT = 150 -- calls per WINDOW
local KICK_LIMIT = 1200
local LOG_SIZE = 50

local DataService
local remotes
local counts = {} -- [Player] = { t, n, warned }
local lastSettings = {} -- [Player] = os.clock()
local log = {}

local function addLog(text: string)
	warn("[Security] " .. text)
	table.insert(log, `{os.date("!%H:%M:%S")} {text}`)
	while #log > LOG_SIZE do
		table.remove(log, 1)
	end
end

function StabilityService.GetLog()
	return table.clone(log)
end

-- ---------------------------------------------------------------
-- Remote monitor
-- ---------------------------------------------------------------
local function record(player: Player, remoteName: string)
	local now = os.clock()
	local c = counts[player]
	if not c or now - c.t > WINDOW then
		counts[player] = { t = now, n = 1, warned = false }
		return
	end
	c.n += 1
	if c.n > KICK_LIMIT then
		addLog(`{player.Name} kicked: {c.n} remote calls in {WINDOW}s (last: {remoteName})`)
		player:Kick("Too many requests. Please rejoin.")
	elseif c.n > WARN_LIMIT and not c.warned then
		c.warned = true
		addLog(`{player.Name} sent {c.n} remote calls in {WINDOW}s (last: {remoteName})`)
	end
end

local function watch(remote)
	if remote:IsA("RemoteEvent") then
		remote.OnServerEvent:Connect(function(player)
			record(player, remote.Name)
		end)
	end
end

-- ---------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------
local SETTING_NAMES = { "SfxOff", "MusicOff" }

local function settingsRecord(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Settings) ~= "table" then
		data.Settings = {}
	end
	for _, name in SETTING_NAMES do
		data.Settings[name] = data.Settings[name] == true
	end
	return data.Settings
end

local function pushSettings(player: Player)
	local rec = settingsRecord(player)
	if rec then
		remotes.SettingsState:FireClient(player, { SfxOff = rec.SfxOff, MusicOff = rec.MusicOff })
	end
end

function StabilityService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "SettingsState", "SettingsSave", "SettingsRequest" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.SettingsSave.OnServerEvent:Connect(function(player, payload)
		if type(payload) ~= "table" then
			return
		end
		local now = os.clock()
		if lastSettings[player] and now - lastSettings[player] < 0.5 then
			return
		end
		lastSettings[player] = now
		local rec = settingsRecord(player)
		if not rec then
			return
		end
		for _, name in SETTING_NAMES do
			rec[name] = payload[name] == true
		end
	end)
	remotes.SettingsRequest.OnServerEvent:Connect(pushSettings)
	DataService.OnLoaded(pushSettings)

	-- Monitor
	for _, child in remotes:GetChildren() do
		watch(child)
	end
	remotes.ChildAdded:Connect(watch)

	Players.PlayerRemoving:Connect(function(player)
		counts[player] = nil
		lastSettings[player] = nil
	end)
end

return StabilityService
'@
Write-ProjectFile 'src/server/Services/StabilityService.luau' $stability

# ---------------------------------------------------------------
# 3. SettingsSync (client)
# ---------------------------------------------------------------
Info "Step 3/7: SettingsSync (client)"
$sync = @'
--!nonstrict
-- SettingsSync (change24): Sound / Music settings server se lo, badalne par server ko bhejo (save hoti hain).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsSync = {}

local NAMES = { "SfxOff", "MusicOff" }

function SettingsSync.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SettingsState")
	local saveRemote = remotes:WaitForChild("SettingsSave")
	local requestRemote = remotes:WaitForChild("SettingsRequest")

	local applying = false
	local token = 0

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" then
			return
		end
		applying = true
		for _, name in NAMES do
			player:SetAttribute(name, state[name] == true)
		end
		applying = false
	end)

	for _, name in NAMES do
		player:GetAttributeChangedSignal(name):Connect(function()
			if applying then
				return
			end
			token += 1
			local mine = token
			task.delay(1, function()
				if token == mine then
					saveRemote:FireServer({
						SfxOff = player:GetAttribute("SfxOff") == true,
						MusicOff = player:GetAttribute("MusicOff") == true,
					})
				end
			end)
		end)
	end

	requestRemote:FireServer()
end

return SettingsSync
'@
Write-ProjectFile 'src/client/SettingsSync.luau' $sync

# ---------------------------------------------------------------
# 4. SettingsUI patch
# ---------------------------------------------------------------
Info "Step 4/7: SettingsUI patch"
Patch-ProjectFile 'src/client/SettingsUI.luau' {
    param($c)
    if ($c.Contains('GetAttributeChangedSignal(attribute)')) { return $c }
    $old = "`t`trefresh()`n`t`tbutton.Activated:Connect(function()"
    $new = "`t`trefresh()`n`t`tplayer:GetAttributeChangedSignal(attribute):Connect(refresh)`n`t`tbutton.Activated:Connect(function()"
    if ($c.Contains($old)) { return $c.Replace($old, $new) }
    Warn "SettingsUI me expected text nahi mila - ON/OFF text server state aane par update nahi hoga (save phir bhi hogi)."
    return $c
}

# ---------------------------------------------------------------
# 5/6. Wiring
# ---------------------------------------------------------------
Info "Step 5/7: Main.server wiring"
Patch-ProjectFile 'src/server/Main.server.luau' {
    param($c)
    if ($c.Contains('StabilityService')) { return $c }
    $marker = 'print(`[{Config.GameName}] Server started'
    $block = "local StabilityService = require(script.Parent.Services.StabilityService)`nStabilityService.Init(DataService) -- settings save + remote monitor (change24); sab services ke BAAD`n`n"
    if ($c.Contains($marker)) { return $c.Replace($marker, $block + $marker) }
    Warn "Main.server.luau me print marker nahi mila - StabilityService.Init(DataService) khud add karo."
    return $c
}

Info "Step 6/7: Main.client wiring"
Patch-ProjectFile 'src/client/Main.client.luau' {
    param($c)
    if ($c.Contains('SettingsSync')) { return $c }
    $marker = 'print(`[{Config.GameName}] Client started'
    $block = "-- Settings save (change24)`nlocal SettingsSync = require(script.Parent.SettingsSync)`nSettingsSync.Init()`n`n"
    if ($c.Contains($marker)) { return $c.Replace($marker, $block + $marker) }
    Warn "Main.client.luau me print marker nahi mila - SettingsSync.Init() khud add karo."
    return $c
}

Info "Step 7/7: version 0.24.0"
Patch-ProjectFile 'src/shared/Config.luau' {
    param($c)
    return $c.Replace('Version = "0.23.0"', 'Version = "0.24.0"')
}

Write-Host ""
Ok "change24 applied (v0.24.0)."
Write-Host "Test (Studio, API Services ON): Play -> coins uthao -> Stop -> dobara Play: coins wapas milne chahiye."
Write-Host "Settings: Sound OFF karo, rejoin -> OFF hi rehna chahiye. Output me '[DataService]' ke koi warn nahi aane chahiye."
Write-Host "Live test: ek account se do alag servers me jaane ki koshish -> dusre ko friendly kick message milna chahiye."