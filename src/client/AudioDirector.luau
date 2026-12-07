--!nonstrict
-- AudioDirector (change58): zone ke hisaab se music (crossfade), din/raat/baarish/zone ambience, aur 3D awaazein.
-- Sab shared/Assets.luau se. Id khali ho to wo cheez chup. Sab sirf is player ke liye (client).
-- Settings: "MusicOff" music band karta hai; "SfxOff" / "SfxVolume" ambience + 3D awaaz par lagte hain.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Assets = require(ReplicatedStorage.Shared.Assets)
local World = require(ReplicatedStorage.Shared.World)

local AudioDirector = {}

local player = Players.LocalPlayer
local cfg = Assets.Audio

local music = nil -- { Sound, Id, Base }
local layers = {} -- [name] = { Sound, Base, Last }
local emitters = {} -- { Sound, Base }

local function sfxScale(): number
	if player:GetAttribute("SfxOff") == true then
		return 0
	end
	local v = player:GetAttribute("SfxVolume")
	return if type(v) == "number" then v else 1
end

local function musicScale(): number
	if player:GetAttribute("MusicOff") == true then
		return 0
	end
	local v = player:GetAttribute("MusicVolume")
	return if type(v) == "number" then v else 1
end

local function fadeTo(sound: Sound, volume: number, seconds: number, destroyAfter: boolean?)
	TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = volume }):Play()
	if destroyAfter then
		task.delay(seconds + 0.2, function()
			if sound.Parent then
				sound:Destroy()
			end
		end)
	end
end

local function newLoop(name: string, url: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = url
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	sound:Play()
	return sound
end

-- ---------- zone / waqt ----------

local function currentZone(): string
	local zone = player:GetAttribute("AreaZone")
	if type(zone) ~= "string" or zone == "" then
		return "Hub"
	end
	return zone
end

local function isNight(): boolean
	local t = Lighting.ClockTime
	return t >= cfg.NightFrom or t < cfg.NightTo
end

local function isRaining(): boolean
	return Workspace:GetAttribute("Weather") == "Rain"
end

-- ---------- music ----------

local function refreshMusic()
	local zone = currentZone()
	local entry = Assets.Music[zone]
	if not entry or Assets.Url(entry.Id) == "" then
		entry = Assets.Music.Default
	end
	local url = if entry then Assets.Url(entry.Id) else ""
	if music and music.Id == url then
		fadeTo(music.Sound, music.Base * musicScale(), 0.6)
		return
	end
	if music then
		fadeTo(music.Sound, 0, cfg.FadeSeconds, true)
		music = nil
	end
	if url == "" then
		return
	end
	local sound = newLoop("HousefullTrack", url)
	music = { Sound = sound, Id = url, Base = entry.Volume or 0.25 }
	fadeTo(sound, music.Base * musicScale(), cfg.FadeSeconds)
end

-- ---------- ambience ----------

local function layerWanted(name: string): boolean
	if name == "Night" then
		return isNight() and not isRaining()
	elseif name == "Rain" then
		return isRaining()
	elseif name == "Day" then
		return not isNight() and not isRaining()
	end
	return currentZone() == name
end

local function refreshLayers()
	local scale = sfxScale()
	for name, layer in layers do
		local target = if layerWanted(name) then layer.Base * scale else 0
		if math.abs(target - layer.Last) > 0.005 then
			layer.Last = target
			fadeTo(layer.Sound, target, cfg.FadeSeconds)
		end
	end
end

local function refreshEmitters()
	local scale = sfxScale()
	for _, e in emitters do
		e.Sound.Volume = e.Base * scale
	end
end

local function buildEmitters()
	local list = Assets.Ambient3D
	if type(list) ~= "table" then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "HousefullAudio"
	folder.Parent = Workspace
	for _, entry in list do
		local url = Assets.Url(entry.Id)
		if url ~= "" then
			local zone = entry.Zone and World.ZoneById[entry.Zone]
			local cx = if zone then zone.X else 0
			local cz = if zone then zone.Z else 0
			local part = Instance.new("Part")
			part.Name = entry.Name or "AudioEmitter"
			part.Size = Vector3.new(1, 1, 1)
			part.Transparency = 1
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Position = Vector3.new(cx + (entry.X or 0), World.GroundY + (entry.Y or 3), cz + (entry.Z or 0))
			part.Parent = folder
			local sound = Instance.new("Sound")
			sound.SoundId = url
			sound.Looped = true
			sound.Volume = 0
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = 8
			sound.RollOffMaxDistance = entry.Range or 60
			sound.Parent = part
			sound:Play()
			table.insert(emitters, { Sound = sound, Base = entry.Volume or 0.4 })
		end
	end
	refreshEmitters()
end

function AudioDirector.Init()
	for name, entry in Assets.Ambience do
		local url = Assets.Url(entry.Id)
		if url ~= "" then
			layers[name] = { Sound = newLoop("Amb" .. name, url), Base = entry.Volume or 0.2, Last = 0 }
		end
	end
	buildEmitters()

	refreshMusic()
	refreshLayers()

	player:GetAttributeChangedSignal("AreaZone"):Connect(function()
		refreshMusic()
		refreshLayers()
	end)
	player:GetAttributeChangedSignal("MusicOff"):Connect(refreshMusic)
	player:GetAttributeChangedSignal("MusicVolume"):Connect(refreshMusic)
	for _, attribute in { "SfxOff", "SfxVolume" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			for _, layer in layers do
				layer.Last = -1 -- zabardasti dobara set
			end
			refreshLayers()
			refreshEmitters()
		end)
	end
	Workspace:GetAttributeChangedSignal("Weather"):Connect(refreshLayers)

	task.spawn(function()
		while true do
			task.wait(cfg.CheckSeconds)
			refreshLayers()
		end
	end)
end

return AudioDirector
