<#
 change58.ps1 - Housefull : Assets & Audio pass (change57 ke baad chalao).
 Chalane ka tareeka (Housefull folder me):   .\change58.ps1        (-Force = apne badle hue naye files bhi dobara likhe)
 Dobara chalana safe hai. Koi backup nahi banta. Aapke Assets.luau me daale hue IDs -Force ke bina kabhi nahi chhede jaate.

 Is change me:
  1. shared/Assets.luau (naya): music / ambience / 3D awaaz / models ka ek registry. Khali Id = band. Built-in engine textures bhi.
  2. client/AudioDirector.luau (naya): zone ke hisaab se music crossfade, din/raat/baarish/zone ambience, 3D awaaz. Sound/Music settings maanta hai
  3. server/Services/AssetLoader.luau (naya): Creator Store models safe load (Script/Remote/Sound hata kar, suspicious reject), zameen par baithata hai
  4. tools/upload-audio.ps1 (naya): assets\music, assets\ambience ki files Open Cloud se upload karke IDs Assets.luau me likhta hai
  5. SettingsUI: Music toggle ab tab dikhta hai jab koi music Id bhara ho. Main.server / Main.client me load. docs/ASSETS.md. Config version 0.58.0
 NOTE: koi asset ID banaya / andaza nahi kiya gaya. Roblox Creator Store yahan se browse nahi hota, isliye IDs aap daalo (docs/ASSETS.md).
#>
param(
    [switch]$Force
)

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

function Normalize([string]$s) { return $s.Replace("`r`n", "`n") }

# Naya file likhta hai. Same ho to kuch nahi. Alag ho (aap ne badla ho) to chhorta hai, -Force se likhta hai.
function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    if ((Test-Path $full) -and -not $Force) {
        $old = Normalize ([System.IO.File]::ReadAllText($full))
        if ($old -ceq $new) { Info "Already up to date: $RelPath"; return }
        Warn "$RelPath pehle se hai aur alag hai. Rakha. Naya likhne ke liye -Force lagao."
        return
    }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

# Ek file me kai (old -> new) badlaav. Done nishani pehle se ho to skip. old ek hi baar na mile to WARN.
function Patch-ProjectFile([string]$RelPath, $Edits) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = (Normalize ([System.IO.File]::ReadAllText($full)))
    $changed = $false
    foreach ($e in $Edits) {
        $old = Normalize $e.Old
        $new = Normalize $e.New
        if ($text.Contains((Normalize $e.Done))) { continue }
        $first = $text.IndexOf($old)
        if ($first -lt 0) { Warn "[$RelPath] anchor nahi mila (skip): $($e.Label)"; continue }
        if ($text.IndexOf($old, $first + 1) -ge 0) { Warn "[$RelPath] anchor kai baar mila (skip): $($e.Label)"; continue }
        $text = $text.Substring(0, $first) + $new + $text.Substring($first + $old.Length)
        $changed = $true
    }
    if ($changed) {
        [System.IO.File]::WriteAllText($full, $text, $Utf8NoBom)
        Ok "Patched: $RelPath"
    } else {
        Info "Already up to date: $RelPath"
    }
}

Info "change58: Assets and Audio"

Write-ProjectFile 'src/shared/Assets.luau' @'
--!nonstrict
-- Assets (change58): saare bahari asset IDs EK jagah (music, ambience, 3D awaaz, models, built-in textures).
-- Khali Id ("") = wo cheez band, game normal chalta hai. Koi ID banaya nahi gaya: apne Creator Store / upload kiye IDs yahan daalo,
-- ya tools\upload-audio.ps1 chalao (assets\music\<Zone>.mp3 ko upload karke IDs khud yahan likh deta hai).
-- Id sirf number ("123456") ya "rbxassetid://123456" dono chalta hai. Volume 0..1.
-- Zone Id: Hub (zone ke bahar), Market, Park, Workshop, Beach, Snow, Tech, Desert, Cave.

local Assets = {}

function Assets.Url(id): string
	if id == nil then
		return ""
	end
	local s = tostring(id)
	if s == "" or s == "0" then
		return ""
	end
	if s:find("rbxassetid://", 1, true) or s:find("rbxasset://", 1, true) then
		return s
	end
	if s:match("^%d+$") then
		return "rbxassetid://" .. s
	end
	return ""
end

Assets.Audio = {
	FadeSeconds = 2.5, -- zone badalne par music crossfade
	CheckSeconds = 2, -- raat / baarish check
	NightFrom = 19, -- raat is ghante se (Lighting.ClockTime)
	NightTo = 5.5,
}

-- Zone ke hisaab se background music. Default = jis zone ka track na ho (ya Hub).
Assets.Music = {
	Default = { Id = "", Volume = 0.25 },
	Market = { Id = "", Volume = 0.25 },
	Park = { Id = "", Volume = 0.25 },
	Workshop = { Id = "", Volume = 0.25 },
	Beach = { Id = "", Volume = 0.25 },
	Snow = { Id = "", Volume = 0.25 },
	Tech = { Id = "", Volume = 0.25 },
	Desert = { Id = "", Volume = 0.25 },
	Cave = { Id = "", Volume = 0.25 },
}

-- Loop hoti ambience (Sound effects ki setting maanti hai). Day / Night / Rain khud chalti hain, baaki zone ke naam se.
Assets.Ambience = {
	Day = { Id = "", Volume = 0.18 },
	Night = { Id = "", Volume = 0.22 },
	Rain = { Id = "", Volume = 0.3 },
	Park = { Id = "", Volume = 0.2 },
	Beach = { Id = "", Volume = 0.25 },
	Snow = { Id = "", Volume = 0.22 },
	Desert = { Id = "", Volume = 0.2 },
	Cave = { Id = "", Volume = 0.22 },
}

-- 3D awaaz (door se halki, paas se tez). X, Z = zone center se offset. Misaal:
-- { Name = "Fountain", Id = "", Zone = "Park", X = 0, Z = 0, Y = 4, Volume = 0.5, Range = 70 },
Assets.Ambient3D = {}

-- Creator Store models (server load karta hai, saare Script hata kar). Id khali = skip. Misaal:
-- { Name = "OakTree", Id = "", Zone = "Park", X = 20, Z = -15, Rot = 0, Scale = 1, Collide = false },
Assets.Models = {}

-- Engine ke apne textures (koi upload / ID nahi chahiye, hamesha maujood)
Assets.Textures = {
	Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
	Fire = "rbxasset://textures/particles/fire_main.dds",
}

-- Free models ki hifazat: Script / Remote / Sound hamesha hata diye jaate hain.
-- Model me itne se zyada Script mile to model suspicious maan kar poora reject.
Assets.Safety = {
	MaxParts = 800,
	RejectIfScripts = 3,
}

return Assets
'@

Write-ProjectFile 'src/client/AudioDirector.luau' @'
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
'@

Write-ProjectFile 'src/server/Services/AssetLoader.luau' @'
--!nonstrict
-- AssetLoader (change58): Assets.Models ke Creator Store models ko safe tareeke se world me lagata hai.
-- Safe = har Script / LocalScript / ModuleScript / Remote / Bindable / Sound hata diya jaata hai; bahut zyada Script wala model reject;
-- bahut bade (MaxParts se zyada) model reject. Sab parts Anchored. Zone ke center se offset, zameen par baithta hai.
-- InsertService.LoadAsset ke liye model public (free) ya aapka apna hona chahiye. Fail ho to sirf warn, game chalta rahe.
-- Init WorldService.Init ke BAAD chalao (World ki zameen tab tak ban chuki hoti hai).

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Assets = require(ReplicatedStorage.Shared.Assets)
local World = require(ReplicatedStorage.Shared.World)

local AssetLoader = {}

local templates = {} -- [assetId] = Model | false

local function isBanned(inst: Instance): boolean
	return inst:IsA("LuaSourceContainer")
		or inst:IsA("RemoteEvent")
		or inst:IsA("RemoteFunction")
		or inst:IsA("BindableEvent")
		or inst:IsA("BindableFunction")
		or inst:IsA("Sound")
end

-- true = model theek hai (kharab cheezein hata di gayin), false = reject
local function sanitize(model: Instance, label: string): boolean
	local scripts = 0
	local parts = 0
	local doomed = {}
	for _, inst in model:GetDescendants() do
		if inst:IsA("LuaSourceContainer") then
			scripts += 1
		end
		if inst:IsA("BasePart") then
			parts += 1
		end
		if isBanned(inst) then
			table.insert(doomed, inst)
		end
	end
	if scripts >= Assets.Safety.RejectIfScripts then
		warn(`[Assets] {label}: {scripts} script mile, model suspicious, reject kiya.`)
		return false
	end
	if parts > Assets.Safety.MaxParts then
		warn(`[Assets] {label}: {parts} parts (limit {Assets.Safety.MaxParts}), bahut bhari, reject kiya.`)
		return false
	end
	for _, inst in doomed do
		inst:Destroy()
	end
	if #doomed > 0 then
		print(`[Assets] {label}: {#doomed} script/remote/sound hata diye.`)
	end
	return true
end

local function loadTemplate(entry)
	local id = tonumber(Assets.Url(entry.Id):match("%d+"))
	if not id then
		return nil
	end
	if templates[id] ~= nil then
		return templates[id] or nil
	end
	local label = entry.Name or tostring(id)
	local ok, container = pcall(InsertService.LoadAsset, InsertService, id)
	if not ok or not container then
		warn(`[Assets] {label} ({id}) load nahi hua: {container}`)
		templates[id] = false
		return nil
	end
	local model = container
	local children = container:GetChildren()
	if #children == 1 then
		model = children[1]
	end
	if not model:IsA("Model") then
		local wrap = Instance.new("Model")
		for _, child in children do
			child.Parent = wrap
		end
		model = wrap
	end
	if not sanitize(model, label) then
		templates[id] = false
		container:Destroy()
		return nil
	end
	model.Parent = nil
	container:Destroy()
	templates[id] = model
	return model
end

local function zoneCenter(zoneId: string?): (number, number)
	local zone = zoneId and World.ZoneById[zoneId]
	if zone then
		return zone.X, zone.Z
	end
	return 0, 0
end

local function place(folder: Folder, entry)
	local template = loadTemplate(entry)
	if not template then
		return
	end
	local model = template:Clone()
	model.Name = entry.Name or "AssetModel"
	local collide = entry.Collide
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
			if collide ~= nil then
				inst.CanCollide = collide
			end
			if inst.Size.Magnitude < 1.5 then
				inst.CastShadow = false
			end
		end
	end
	if entry.Scale and entry.Scale ~= 1 then
		pcall(function()
			model:ScaleTo(entry.Scale)
		end)
	end
	local cx, cz = zoneCenter(entry.Zone)
	local x, z = cx + (entry.X or 0), cz + (entry.Z or 0)
	model:PivotTo(CFrame.new(x, World.GroundY, z) * CFrame.Angles(0, math.rad(entry.Rot or 0), 0))
	-- zameen par baithao: model ka sabse neecha hissa = ground
	local boxCf, boxSize = model:GetBoundingBox()
	local bottom = boxCf.Position.Y - boxSize.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, World.GroundY + (entry.Y or 0) - bottom, 0))
	model.Parent = folder
end

function AssetLoader.Init()
	local list = Assets.Models
	if type(list) ~= "table" or #list == 0 then
		return
	end
	local folder = Workspace:FindFirstChild("WorldAssets")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "WorldAssets"
		folder.Parent = Workspace
	end
	for _, entry in list do
		if Assets.Url(entry.Id) ~= "" then
			task.spawn(function()
				local ok, err = pcall(place, folder, entry)
				if not ok then
					warn(`[Assets] {entry.Name or entry.Id} lagane me galti: {err}`)
				end
			end)
		end
	end
end

return AssetLoader
'@

Write-ProjectFile 'tools/upload-audio.ps1' @'
<#
 upload-audio.ps1 - assets\music\<Zone>.mp3 aur assets\ambience\<Name>.mp3 ko Roblox par upload karke ID src\shared\Assets.luau me likhta hai.
 Chalane se pehle (ek baar): Creator Hub > Open Cloud > API Keys me key banao (Assets: Read + Write), phir PowerShell me:
   $env:ROBLOX_API_KEY = "aapki-key"
   .\tools\upload-audio.ps1 -UserId 123456789        (group ho to -GroupId 123456)
 File ke naam Assets.luau ke key se milne chahiye, jaise Park.mp3, Beach.ogg, Rain.mp3, Night.mp3, Default.mp3.
 Sirf aisi audio upload karo jiska haq aapke paas ho (apni banayi / licensed / CC0). Jo key pehle se ID rakhti hai use chhod deta hai (-Force = dobara upload).
#>
param(
    [string]$UserId = $env:ROBLOX_USER_ID,
    [string]$GroupId = $env:ROBLOX_GROUP_ID,
    [string]$ApiKey = $env:ROBLOX_API_KEY,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path $PSScriptRoot -Parent
if (-not $Root) { $Root = (Get-Location).Path }
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
Add-Type -AssemblyName System.Net.Http

if (-not $ApiKey) { Write-Host "ROBLOX_API_KEY set nahi hai." -ForegroundColor Red; exit 1 }
if (-not $UserId -and -not $GroupId) { Write-Host "-UserId ya -GroupId do." -ForegroundColor Red; exit 1 }

$assetsFile = Join-Path $Root 'src\shared\Assets.luau'
$text = [System.IO.File]::ReadAllText($assetsFile).Replace("`r`n", "`n")

function Get-Section([string]$name) {
    $m = [regex]::Match($text, "(?s)Assets\.$name = \{.*?\n\}")
    return $m
}

function Test-HasId([string]$section, [string]$key) {
    $m = Get-Section $section
    if (-not $m.Success) { return $null }
    $k = [regex]::Match($m.Value, "(?m)^\t$key = \{ Id = `"([^`"]*)`"")
    if (-not $k.Success) { return $null }
    return ($k.Groups[1].Value -ne '')
}

function Set-AssetId([string]$section, [string]$key, [string]$id) {
    $m = Get-Section $section
    $new = [regex]::Replace($m.Value, "(?m)^(\t$key = \{ Id = `")[^`"]*(`")", "`${1}$id`${2}")
    $script:text = $text.Substring(0, $m.Index) + $new + $text.Substring($m.Index + $m.Length)
}

function Send-Audio([string]$path, [string]$name) {
    $ext = [System.IO.Path]::GetExtension($path).ToLower()
    $mime = switch ($ext) { '.mp3' { 'audio/mpeg' } '.ogg' { 'audio/ogg' } '.wav' { 'audio/wav' } default { throw "Format $ext nahi chalta (mp3/ogg/wav)" } }
    $creator = if ($GroupId) { @{ groupId = "$GroupId" } } else { @{ userId = "$UserId" } }
    $meta = @{ assetType = 'Audio'; displayName = "Housefull $name"; description = 'Housefull game audio'; creationContext = @{ creator = $creator } } | ConvertTo-Json -Depth 6 -Compress

    $client = New-Object System.Net.Http.HttpClient
    $client.DefaultRequestHeaders.Add('x-api-key', $ApiKey)
    $form = New-Object System.Net.Http.MultipartFormDataContent
    $form.Add((New-Object System.Net.Http.StringContent($meta, [System.Text.Encoding]::UTF8, 'application/json')), 'request')
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $file = New-Object System.Net.Http.ByteArrayContent(,$bytes)
    $file.Headers.ContentType = New-Object System.Net.Http.Headers.MediaTypeHeaderValue($mime)
    $form.Add($file, 'fileContent', [System.IO.Path]::GetFileName($path))

    $resp = $client.PostAsync('https://apis.roblox.com/assets/v1/assets', $form).Result
    $body = $resp.Content.ReadAsStringAsync().Result
    if (-not $resp.IsSuccessStatusCode) { throw "Upload fail ($($resp.StatusCode)): $body" }
    $op = $body | ConvertFrom-Json
    $opPath = $op.path
    for ($i = 0; $i -lt 40; $i++) {
        if ($op.done) { break }
        Start-Sleep -Seconds 3
        $op = Invoke-RestMethod -Uri "https://apis.roblox.com/assets/v1/$opPath" -Headers @{ 'x-api-key' = $ApiKey }
    }
    if (-not $op.done) { throw "Moderation abhi chal rahi hai, thodi der baad dobara chalao ($opPath)" }
    if ($op.error) { throw "Roblox ne reject kiya: $($op.error.message)" }
    return $op.response.assetId
}

$jobs = @(
    @{ Dir = 'assets\music'; Section = 'Music' },
    @{ Dir = 'assets\ambience'; Section = 'Ambience' }
)
$done = 0
foreach ($job in $jobs) {
    $dir = Join-Path $Root $job.Dir
    if (-not (Test-Path $dir)) { continue }
    foreach ($f in Get-ChildItem $dir -File | Where-Object { $_.Extension -match '^\.(mp3|ogg|wav)$' }) {
        $key = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        $has = Test-HasId $job.Section $key
        if ($null -eq $has) { Write-Host "[WARN] $($job.Section).$key Assets.luau me nahi hai, $($f.Name) chhoda" -ForegroundColor Yellow; continue }
        if ($has -and -not $Force) { Write-Host "[INFO] $($job.Section).$key me ID pehle se hai, chhoda (-Force se dobara)" -ForegroundColor Cyan; continue }
        Write-Host "[INFO] Upload: $($f.Name)" -ForegroundColor Cyan
        try {
            $id = Send-Audio $f.FullName $key
            Set-AssetId $job.Section $key "$id"
            [System.IO.File]::WriteAllText($assetsFile, $text, $Utf8NoBom)
            Write-Host "[ OK ] $($job.Section).$key = $id" -ForegroundColor Green
            $done++
        } catch {
            Write-Host "[FAIL] $($f.Name): $($_.Exception.Message)" -ForegroundColor Red
        }
    }
}
Write-Host "Khatam: $done audio upload hui. Studio me Rojo se sync karo." -ForegroundColor Green
'@

Write-ProjectFile 'docs/ASSETS.md' @'
# Housefull assets (change58)

Saare bahari asset IDs `src/shared/Assets.luau` me. Khali Id = wo cheez band (game normal).

## Music / ambience
1. Apni audio chuno (Creator Store me "Audio" tab, ya apni banayi / licensed / CC0). Sirf wahi jo aapke use ke liye allowed ho.
2. Ya to Id seedha `Assets.Music.Park.Id = "123456"` me likho,
3. Ya file `assets/music/Park.mp3` (ambience: `assets/ambience/Rain.mp3`) rakho aur `$env:ROBLOX_API_KEY` set karke `.\tools\upload-audio.ps1 -UserId <id>` chalao. IDs khud likh jaate hain.

Music zone badalte hi crossfade hota hai. Settings ka "Music" toggle ab tab dikhta hai jab koi music Id bhara ho.
Ambience: Day / Night / Rain khud, baaki zone ke naam se. Ambience + 3D awaaz "Sound effects" ki setting maanti hain.

## Models (Creator Store)
`Assets.Models` me entry daalo: `{ Name = "OakTree", Id = "<assetId>", Zone = "Park", X = 20, Z = -15, Rot = 0, Scale = 1, Collide = false }`.
Server load karte waqt Script / Remote / Sound sab hata deta hai, 3+ Script wale model ko reject karta hai, 800 se zyada parts wale ko reject karta hai.
Phir bhi pehle model Studio me khud dekho (Toolbox me insert karke Scripts check karo). Sirf public / apne models LoadAsset se chalte hain.

## 3D awaaz
`Assets.Ambient3D` me `{ Name = "Fountain", Id = "<audioId>", Zone = "Park", X = 0, Z = 0, Y = 4, Volume = 0.5, Range = 70 }`.
'@

Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'
       Old = @'
	Version = "0.57.0",
'@
       New = @'
	Version = "0.58.0",
'@
       Done = @'
	Version = "0.58.0",
'@ }
)

Patch-ProjectFile 'src/server/Main.server.luau' @(
    @{ Label = 'AssetLoader'
       Old = @'
local AnalyticsHooks = require(script.Parent.Services.AnalyticsHooks)
'@
       New = @'
local AssetLoader = require(script.Parent.Services.AssetLoader)
AssetLoader.Init() -- Creator Store models + safe load (change58); WorldService ke BAAD

local AnalyticsHooks = require(script.Parent.Services.AnalyticsHooks)
'@
       Done = @'
AssetLoader.Init()
'@ }
)

Patch-ProjectFile 'src/client/Main.client.luau' @(
    @{ Label = 'AudioDirector'
       Old = @'
"BuildingFX", "ClaimFX" }
'@
       New = @'
"BuildingFX", "ClaimFX", "AudioDirector" }
'@
       Done = @'
"ClaimFX", "AudioDirector" }
'@ }
)

Patch-ProjectFile 'src/client/SettingsUI.luau' @(
    @{ Label = 'HAS_MUSIC const'
       Old = @'
local MUSIC_ID = ""
local MUSIC_VOLUME = 0.25
'@
       New = @'
local MUSIC_ID = ""
local MUSIC_VOLUME = 0.25

-- change58: zone music shared/Assets.luau se (AudioDirector). Koi Id bhara ho to Music toggle dikhao.
local HAS_MUSIC = MUSIC_ID ~= ""
do
	local ok, Assets = pcall(function()
		return require(ReplicatedStorage.Shared.Assets)
	end)
	if ok and type(Assets) == "table" then
		for _, entry in Assets.Music do
			if Assets.Url(entry.Id) ~= "" then
				HAS_MUSIC = true
			end
		end
	end
end
'@
       Done = @'
local HAS_MUSIC
'@ }
    @{ Label = 'rowCount'
       Old = @'
	local rowCount = if MUSIC_ID ~= "" then 3 else 2
'@
       New = @'
	local rowCount = if HAS_MUSIC then 3 else 2
'@
       Done = @'
if HAS_MUSIC then 3 else 2
'@ }
    @{ Label = 'music toggle row'
       Old = @'
	if MUSIC_ID ~= "" then
		makeToggleRow("Music", "MusicOff")
'@
       New = @'
	if HAS_MUSIC then
		makeToggleRow("Music", "MusicOff")
'@
       Done = @'
	if HAS_MUSIC then
		makeToggleRow("Music", "MusicOff")
'@ }
)

Write-Host ""
Ok "change58 tayyar. Rojo sync karo. Music / ambience / models ke liye docs\ASSETS.md dekho (IDs khali hain, abhi sab chup)."