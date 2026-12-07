<#
 change57.ps1 - Housefull : Animation Pass 2/9 - CHARACTER v2 (change56 ke baad chalao).
 Chalane ka tareeka (Housefull folder me):   .\change57.ps1        (-Force = apne badle hue naye files bhi dobara likhe)
 Dobara chalana safe hai. Koi backup nahi banta. Sirf client-side visual: WalkSpeed / gameplay / data nahi badalta.

 Is change me:
  1. Crouch: C ya Left Ctrl pakdo (dheere chalte / khade hue jhukna). Daudte hue C dabao = Slide (chhota, FOV kick + sound)
  2. Carry: Courier / delivery jobs me peeth ke saamne package + dono haath aage. Job khatam = package chhota hokar ghaib
  3. Idle fidget: 3+ second khade raho to kabhi idhar-udhar dekhna, kabhi angdai (random gap)
  4. client/CharacterMove.luau (naya), CharacterAnim.luau me Extra pose hooks, Animations.Character2 settings, Main.client me load
  5. Config version 0.57.0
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

Info "change57: Character v2"

Write-ProjectFile 'src/client/CharacterMove.luau' @'
--!nonstrict
-- CharacterMove (change57): Crouch / Slide / Carry / Idle fidget. Sab sirf is player ki screen par (visual).
-- CharacterAnim.Extra (Crouch, Slide, Carry, Look, Stretch: 0..1) likhta hai; CharacterAnim un se Motor6D pose banata hai.
-- WalkSpeed nahi chhedta (speed upgrades server se aate hain). "ReduceMotion" ho to sab band.
-- Settings: Animations.Character2.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local Sfx = require(script.Parent.Sfx)
local CharacterAnim = require(script.Parent.CharacterAnim)

local CharacterMove = {}

local player = Players.LocalPlayer
local cfg = Animations.Character2
local extra = CharacterAnim.Extra

local crouchHeld = false
local slideStart = -100
local lastSlide = -100
local carrying = false
local package = nil
local fidget = nil
local idleTime = 0
local nextFidget = os.clock() + 6

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function rig()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return character, humanoid, root
	end
	return nil, nil, nil
end

local function flatSpeed(root: BasePart): number
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

-- ---------------------------------------------------------------- Carry package
local function removePackage(animated: boolean)
	local p = package
	package = nil
	if not p or not p.Parent then
		return
	end
	if animated and not reduced() then
		TweenService:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Size = Vector3.new(0.1, 0.1, 0.1),
			Transparency = 1,
		}):Play()
		task.delay(0.25, function()
			p:Destroy()
		end)
	else
		p:Destroy()
	end
end

local function buildPackage(animated: boolean)
	removePackage(false)
	local character = player.Character
	local torso = character and character:FindFirstChild("UpperTorso")
	if not torso then
		return
	end
	local part = Instance.new("Part")
	part.Name = "CarryPackage"
	part.Color = cfg.PackageColor
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	local animate = animated and not reduced()
	part.Size = if animate then Vector3.new(0.2, 0.2, 0.2) else cfg.PackageSize
	part.CFrame = torso.CFrame * cfg.PackageOffset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = part
	weld.Parent = part
	part.Parent = character
	package = part
	if animate then
		TweenService:Create(part, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = cfg.PackageSize }):Play()
	end
end

local function setCarry(on: boolean)
	if on == carrying then
		return
	end
	carrying = on
	if on then
		buildPackage(true)
		CharacterAnim.Play("Pickup")
		Sfx.Play("Pop")
	else
		removePackage(true)
		CharacterAnim.Play("Interact")
		Sfx.Play("Pop", 0.1)
	end
end

-- ---------------------------------------------------------------- Update
local function update(dt: number)
	if reduced() then
		extra.Crouch, extra.Slide, extra.Carry, extra.Look, extra.Stretch = 0, 0, 0, 0, 0
		return
	end
	local character, humanoid, root = rig()
	if not character then
		return
	end
	local now = os.clock()
	local speed = flatSpeed(root)
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local alpha = 1 - math.exp(-dt * 10)

	-- Slide: shuru me jaldi neeche, aakhir me dheere wapas
	local slideT = (now - slideStart) / cfg.SlideTime
	local sliding = slideT >= 0 and slideT < 1
	extra.Slide = if sliding then smooth(math.min(slideT / 0.2, 1, (1 - slideT) / 0.35)) else 0

	-- Crouch: sirf dheere / khade hue (daudte waqt khada rehta hai)
	local crouchTarget = if crouchHeld and grounded and not sliding and speed < cfg.CrouchMaxSpeed then 1 else 0
	extra.Crouch += (crouchTarget - extra.Crouch) * alpha

	extra.Carry += ((if carrying then 1 else 0) - extra.Carry) * alpha

	-- Idle fidget
	local standing = speed < 1 and grounded and extra.Crouch < 0.1 and not carrying
	if standing then
		idleTime += dt
	else
		idleTime = 0
		fidget = nil
	end
	if fidget then
		local f = (now - fidget.Start) / fidget.Duration
		if f >= 1 then
			fidget = nil
			nextFidget = now + math.random(cfg.FidgetMin, cfg.FidgetMax)
		else
			local w = smooth(math.sin(f * math.pi))
			if fidget.Kind == "Look" then
				extra.Look = fidget.Dir * cfg.LookYaw * w
			else
				extra.Stretch = w
			end
		end
	elseif standing and idleTime > 3 and now >= nextFidget then
		local look = math.random() < 0.6
		fidget = {
			Kind = if look then "Look" else "Stretch",
			Start = now,
			Duration = if look then cfg.LookTime else cfg.StretchTime,
			Dir = if math.random() < 0.5 then -1 else 1,
		}
	end
	if not fidget then
		local decay = math.exp(-dt * 8)
		extra.Look *= decay
		extra.Stretch *= decay
	end
end

local function isCrouchKey(input: InputObject): boolean
	return input.KeyCode == cfg.CrouchKey or input.KeyCode == Enum.KeyCode.LeftControl
end

function CharacterMove.IsCarrying(): boolean
	return carrying
end

function CharacterMove.Init()
	RunService.RenderStepped:Connect(update)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not isCrouchKey(input) then
			return
		end
		crouchHeld = true
		if reduced() then
			return
		end
		local character, humanoid, root = rig()
		if not character then
			return
		end
		local now = os.clock()
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
		if grounded and flatSpeed(root) >= cfg.SlideMinSpeed and now - lastSlide > cfg.SlideCooldown then
			slideStart = now
			lastSlide = now
			Sfx.Play("Slide")
			local ok, CameraFX = pcall(require, script.Parent.CameraFX)
			if ok and type(CameraFX) == "table" and CameraFX.Zoom then
				CameraFX.Zoom(cfg.SlideFov)
			end
		elseif grounded then
			Sfx.Play("Crouch")
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if isCrouchKey(input) then
			crouchHeld = false
		end
	end)

	-- Delivery jobs (Courier ...): jab tak job chal rahi hai package utha kar chalo
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
		local jobUpdate = remotes and remotes:WaitForChild("JobUpdate", 15)
		if not jobUpdate then
			return
		end
		jobUpdate.OnClientEvent:Connect(function(data)
			setCarry(type(data) == "table" and data.ShowDistance == true)
		end)
	end)

	-- Respawn ke baad job chal rahi ho to package dobara
	player.CharacterAdded:Connect(function()
		package = nil
		if carrying then
			task.wait(1)
			if carrying then
				buildPackage(false)
			end
		end
	end)
end

return CharacterMove
'@

Patch-ProjectFile 'src/shared/Animations.luau' @(
    @{
        Label = 'Animations.Character2'
        Done  = 'Animations.Character2'
        Old   = 'return Animations'
        New   = @'
-- change57: character v2 (CharacterMove.luau)
Animations.Character2 = {
	CrouchKey = Enum.KeyCode.C, -- pakdo = jhukna; daudte hue dabao = slide (Left Ctrl bhi chalta hai)
	CrouchMaxSpeed = 10, -- isse tez chalne par khada rehta hai
	SlideMinSpeed = 15, -- slide ke liye kam se kam raftar (studs/s)
	SlideTime = 0.7,
	SlideCooldown = 1.2,
	SlideFov = 3, -- slide par FOV kick (degrees)
	FidgetMin = 7, -- khade hone par idhar-udhar dekhne / angdai ke beech ka gap (seconds)
	FidgetMax = 14,
	LookYaw = 0.7, -- radians
	LookTime = 2.6,
	StretchTime = 1.8,
	PackageSize = Vector3.new(1.3, 1.1, 1.1),
	PackageOffset = CFrame.new(0, -0.15, -1.2),
	PackageColor = Color3.fromRGB(196, 148, 98),
}

return Animations
'@
    }
)

Patch-ProjectFile 'src/client/CharacterAnim.luau' @(
    @{
        Label = 'Extra pose table'
        Done  = 'CharacterAnim.Extra'
        Old   = 'local CharacterAnim = {}'
        New   = @'
local CharacterAnim = {}

-- change57: CharacterMove in values ko likhta hai (0..1): jhukna, slide, saaman uthana, idhar-udhar dekhna, angdai
CharacterAnim.Extra = { Crouch = 0, Slide = 0, Carry = 0, Look = 0, Stretch = 0 }
local extra = CharacterAnim.Extra
'@
    },
    @{
        Label = 'root dip'
        Done  = 'extra.Slide * 0.45'
        Old   = 'local rootOffset = CFrame.new(0, hop - landKick * cfg.LandDip, 0)'
        New   = 'local rootOffset = CFrame.new(0, hop - landKick * cfg.LandDip - extra.Crouch * 0.5 - extra.Slide * 0.45, 0)'
    },
    @{
        Label = 'waist'
        Done  = 'extra.Stretch * 0.12'
        Old   = '- wk * 0.22 * swing, 0, s.Bank)'
        New   = '- wk * 0.22 * swing - extra.Crouch * 0.3 + extra.Slide * 0.5 + extra.Stretch * 0.12, 0, s.Bank)'
    },
    @{
        Label = 'neck'
        Done  = 'extra.Look,'
        Old   = '+ wk * 0.1 * swing, 0, -s.Bank * 0.6)'
        New   = '+ wk * 0.1 * swing + extra.Crouch * 0.2 - extra.Slide * 0.3, extra.Look, -s.Bank * 0.6)'
    },
    @{
        Label = 'right arm stretch'
        Done  = 'extra.Stretch * 2.4'
        Old   = 'local right = s.Air * 0.5 + sway + '
        New   = 'local right = s.Air * 0.5 + sway + extra.Stretch * 2.4 + '
    },
    @{
        Label = 'left arm stretch'
        Done  = 'extra.Stretch * 2.3'
        Old   = 'local left = s.Air * 0.5 - sway + '
        New   = 'local left = s.Air * 0.5 - sway + extra.Stretch * 2.3 + '
    },
    @{
        Label = 'right arm carry'
        Done  = 'extra.Carry * 1.3'
        Old   = 'local reachRight = wr * 1.1 + wi * 0.9 + wk * (0.2 + 2.0 * swing)'
        New   = 'local reachRight = wr * 1.1 + wi * 0.9 + wk * (0.2 + 2.0 * swing) + extra.Carry * 1.3'
    },
    @{
        Label = 'left arm carry'
        Done  = 'extra.Carry * 1.25'
        Old   = 'local reachLeft = wi * 0.9 + wk * (0.1 + 1.2 * swing)'
        New   = 'local reachLeft = wi * 0.9 + wk * (0.1 + 1.2 * swing) + extra.Carry * 1.25'
    }
)

Patch-ProjectFile 'src/client/Main.client.luau' @(
    @{
        Label = 'CharacterMove load'
        Done  = '"CharacterMove"'
        Old   = '"CharacterAnim", "CameraFX", "UIMotion"'
        New   = '"CharacterAnim", "CharacterMove", "CameraFX", "UIMotion"'
    }
)

Patch-ProjectFile 'src/shared/Config.luau' @(
    @{
        Label = 'Version 0.57.0'
        Done  = 'Version = "0.57.0"'
        Old   = 'Version = "0.56.0"'
        New   = 'Version = "0.57.0"'
    }
)

Info "change57 khatam. Test: C pakdo (jhukna), daudte hue C (slide), Courier job (package), 3 sec khade raho (fidget). Agla: change58 (Pets v2)."