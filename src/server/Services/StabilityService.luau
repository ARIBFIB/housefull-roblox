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