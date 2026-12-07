<#
 change5.ps1 - Housefull : Animation System (character, camera, UI, rewards, world, furniture, pets, day/night, weather).
 change4 ke baad chalao: .\change5.ps1   (dobara chalane par kuch nahi badalta)
 - Koi _backup nahi banta. Purana _backup folder aur uski .gitignore line is script se hat jati hai.
 - Sab animation sirf visual hai (client-side). Gameplay, coins, data kuch nahi badalta.
 - Sirf ASCII.
#>
param([switch]$Force)

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

function Normalize([string]$s) { return $s.Replace("`r`n", "`n") }

# Naya file likhta hai. Pehle se maujood aur same ho to kuch nahi. Alag ho (aap ne badla ho) to chhorta hai, -Force se likhta hai.
function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    if ((Test-Path $full) -and -not $Force) {
        $old = Normalize ([System.IO.File]::ReadAllText($full))
        if ($old -ceq $new) { Info "Already up to date: $RelPath"; return }
        Warn "$RelPath pehle se hai aur alag hai (aap ne badla hoga). Rakha. Naya likhne ke liye -Force lagao."
        return
    }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

# Ek file me kai (old -> new) badlaav. Har badlaav ke liye:
#   - agar Done (nishani) pehle se file me hai -> skip (idempotent)
#   - agar old ek hi baar nahi mila -> WARN (file badal chuki hogi)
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

# Regex se hataata hai (CRLF / LF dono chalta hai). Match na mile to kuch nahi (idempotent).
function Strip-Regex([string]$RelPath, [string]$Pattern, [string]$Label) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = [System.IO.File]::ReadAllText($full)
    $new = [regex]::Replace($text, $Pattern, '')
    if ($new -ceq $text) { Info "Already clean: $RelPath ($Label)"; return }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Removed ($Label): $RelPath"
}

# Plain text badalta hai. Na mile to kuch nahi.
function Replace-Text([string]$RelPath, [string]$From, [string]$To, [string]$Label) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = [System.IO.File]::ReadAllText($full)
    if (-not $text.Contains($From)) { Info "Already clean: $RelPath ($Label)"; return }
    [System.IO.File]::WriteAllText($full, $text.Replace($From, $To), $Utf8NoBom)
    Ok "Fixed ($Label): $RelPath"
}

if (-not (Test-Path (Join-Path $Root 'src/client/UIPolish.luau')) -or -not (Test-Path (Join-Path $Root 'src/shared/Theme.luau'))) {
    Warn "Housefull project folder nahi mila (src/client/UIPolish.luau missing). Script ko project ke root me rakh kar chalao. Ab ruk raha hoon."
    return
}

# ---------------------------------------------------------------------------------------------
# 0. Backup safai: purana _backup folder aur uski .gitignore line hatao. Ye script koi backup nahi banata.
# ---------------------------------------------------------------------------------------------
$backupDir = Join-Path $Root '_backup'
if (Test-Path -LiteralPath $backupDir) {
    Remove-Item -LiteralPath $backupDir -Recurse -Force
    Ok "Removed old backup folder: _backup"
} else {
    Info "No _backup folder (already clean)"
}
Strip-Regex '.gitignore' '(?m)^_backup/[ \t]*\r?\n?' '_backup ignore line'

# ---------------------------------------------------------------------------------------------
# 1. shared/Animations.luau : saari animation settings ek jagah
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- Animations (change5): poore animation system ki settings ek jagah.
-- Sab kuch client-side visual hai: gameplay, coins, data kuch nahi badalta.
-- Accessibility: Player attribute "ReduceMotion" = true ho to shake / zoom / flash / confetti / poses band ho jate hain.

local Animations = {}

-- Custom Roblox animation assets. Animation Editor me banao, publish karo, ID yahan daalo: "rbxassetid://123".
-- "" = built-in procedural pose chalega (koi asset nahi chahiye). ID daalte hi wahi track Action priority par chalega.
Animations.Ids = {
	Celebrate = "",
	Pickup = "",
	Interact = "",
	Wave = "",
}
Animations.TrackPriority = Enum.AnimationPriority.Action

Animations.Character = {
	BreathSpeed = 1.7, -- saans ki raftar
	BreathAmount = 0.02, -- radians
	LeanStart = 8, -- studs/s: isse tez chalne par thoda aage jhukta hai
	LeanFull = 28, -- is raftar par poora jhukaav
	LeanMax = 0.2, -- radians
	BankMax = 0.12, -- mudte waqt side jhukaav
	LandDip = 0.18, -- studs: girne ke baad body ka dhansna
}

-- Pose ki lambai (seconds)
Animations.Poses = {
	Celebrate = 1.6,
	Pickup = 0.32,
	Interact = 0.45,
	Wave = 1.5,
}

Animations.Camera = {
	SprintFov = 5, -- tez chalne par FOV itna badhta hai (degrees)
	ShakeMax = 0.45, -- studs (bahut halka)
}

Animations.World = {
	TreeSway = 0.05, -- radians
	GearSpeed = 0.4, -- rad/s
	CloudCount = 9,
	CloudSpeed = 3, -- studs/s
	NpcCullDistance = 140, -- isse door NPC animate nahi hote (performance)
}

Animations.Day = { Enabled = true, LengthSeconds = 1200, StartHour = 15 } -- 1 poora din = 20 min
Animations.Weather = { Enabled = true, FirstGap = 240, MinGap = 420, MaxGap = 900, MinLength = 60, MaxLength = 120 }

-- Notify text -> effect (pehla match jeet-ta hai). Pattern = Lua string pattern. Naya event = yahan sirf ek line.
Animations.Notify = {
	{ "Achievement unlocked", "Achievement" },
	{ "^Welcome to ", "Rebirth" },
	{ "House upgraded", "Upgrade" },
	{ "upgraded to", "Sparkle" },
	{ "^Bought ", "Purchase" },
	{ "unlocked", "Unlock" },
	{ "complete!", "Reward" },
	{ "^Secret found", "Reward" },
	{ "^Errand done", "Reward" },
	{ "^Bank chore done", "Reward" },
	{ "^Loan repaid", "Reward" },
	{ "^Fusion complete", "Sparkle" },
	{ "^Collected %+", "Reward" },
	{ "^Job level up", "Sparkle" },
}

return Animations
'@
Write-ProjectFile 'src/shared/Animations.luau' $c

# ---------------------------------------------------------------------------------------------
# 2. client/CharacterAnim.luau : saans, jhukna, landing, hawa me haath, Celebrate / Pickup / Interact / Wave
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- CharacterAnim (change5): character ko zinda dikhane wali animation (R15).
-- Default Animate script ko chhue baghair Motor6D.C0 par chhote offsets lagata hai, isliye walk / run / jump / swim / climb
-- ke default animations waise hi chalte hain. Saans, tez chalne par aage jhukna, mudte waqt jhukaav, landing dip,
-- hawa me haath, aur Celebrate / Pickup / Interact / Wave poses.
-- Animations.Ids me asli animation ID daalo to wahi track (Action priority) chalega.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local Sfx = require(script.Parent.Sfx)

local CharacterAnim = {}

local player = Players.LocalPlayer
local cfg = Animations.Character

local state = nil
local pulses = {} -- [name] = { Start, Duration }
local landKick = 0
local lastPickup = 0

local OFF_STATES = {
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.PlatformStanding] = true,
}

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

-- Pose ka zor (0..1): pehle 20% me upar, beech me ruka, aakhri 30% me neeche
local function weightOf(name: string): number
	local p = pulses[name]
	if not p then
		return 0
	end
	local age = os.clock() - p.Start
	if age >= p.Duration then
		pulses[name] = nil
		return 0
	end
	local f = age / p.Duration
	return smooth(math.min(f / 0.2, 1, (1 - f) / 0.3))
end

local function joint(part: Instance?, name: string)
	local motor = part and part:FindFirstChild(name)
	if motor and motor:IsA("Motor6D") then
		return { Motor = motor, C0 = motor.C0 }
	end
	return nil
end

local function bind(character: Model)
	state = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local rootPart = character:WaitForChild("HumanoidRootPart", 10)
	local lower = character:WaitForChild("LowerTorso", 10)
	local upper = character:WaitForChild("UpperTorso", 10)
	local head = character:WaitForChild("Head", 10)
	local rightArm = character:WaitForChild("RightUpperArm", 10)
	local leftArm = character:WaitForChild("LeftUpperArm", 10)
	if not (rootPart and lower and upper and head and rightArm and leftArm) then
		return
	end
	local joints = {
		Root = joint(lower, "Root"),
		Waist = joint(upper, "Waist"),
		Neck = joint(head, "Neck"),
		RightShoulder = joint(rightArm, "RightShoulder"),
		LeftShoulder = joint(leftArm, "LeftShoulder"),
	}
	if not (joints.Root and joints.Waist and joints.Neck and joints.RightShoulder and joints.LeftShoulder) then
		return
	end
	local s = {
		Character = character,
		Humanoid = humanoid,
		RootPart = rootPart,
		Joints = joints,
		Animator = humanoid:FindFirstChildOfClass("Animator"),
		Tracks = {},
		Lean = 0,
		Bank = 0,
		Air = 0,
		MaxFall = 0,
		Reset = false,
	}
	humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed then
			local f = math.clamp((s.MaxFall - 20) / 60, 0, 1)
			s.MaxFall = 0
			if f > 0 and not reduced() then
				landKick = math.max(landKick, 0.25 + 0.75 * f)
				if f > 0.5 then
					Sfx.Play("Thud")
				end
			end
		end
	end)
	state = s
end

local function update(dt: number)
	local s = state
	if not s then
		return
	end
	if not s.Character.Parent then
		state = nil
		return
	end
	local humanoid = s.Humanoid
	if humanoid.Health <= 0 then
		return
	end
	local joints = s.Joints
	local hState = humanoid:GetState()

	-- Reduce motion / baithna / chadhna / tairna: C0 original par wapas, kuch nahi lagana
	if reduced() or humanoid.Sit or OFF_STATES[hState] then
		if not s.Reset then
			s.Reset = true
			landKick = 0
			for _, j in joints do
				j.Motor.C0 = j.C0
			end
		end
		return
	end
	s.Reset = false

	local t = os.clock()
	local rootPart = s.RootPart
	local vel = rootPart.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local alpha = 1 - math.exp(-dt * 10)

	if vel.Y < 0 then
		s.MaxFall = math.max(s.MaxFall, -vel.Y)
	end

	local airborne = hState == Enum.HumanoidStateType.Freefall or hState == Enum.HumanoidStateType.Jumping
	local targetLean = smooth((speed - cfg.LeanStart) / (cfg.LeanFull - cfg.LeanStart)) * cfg.LeanMax
	s.Lean += (targetLean - s.Lean) * alpha
	local angY = rootPart.AssemblyAngularVelocity.Y
	local targetBank = math.clamp(angY * 0.03, -cfg.BankMax, cfg.BankMax) * math.clamp(speed / 14, 0, 1)
	s.Bank += (targetBank - s.Bank) * alpha
	s.Air += ((if airborne then 1 else 0) - s.Air) * (1 - math.exp(-dt * 8))
	landKick *= math.exp(-dt * 8)

	local idle = 1 - math.clamp(speed / 5, 0, 1)
	local breath = math.sin(t * cfg.BreathSpeed) * cfg.BreathAmount * (0.35 + 0.65 * idle)

	local wc = weightOf("Celebrate")
	local wr = weightOf("Pickup")
	local wi = weightOf("Interact")
	local ww = weightOf("Wave")
	local hop = wc * 0.45 * math.abs(math.sin(t * 9))

	-- Body
	local rootOffset = CFrame.new(0, hop - landKick * cfg.LandDip, 0)
	local waistOffset = CFrame.new(0, breath * 4, 0)
		* CFrame.Angles(-s.Lean + breath - landKick * 0.25 - wr * 0.12 - wi * 0.1, 0, s.Bank)
	local neckOffset = CFrame.Angles(s.Lean * 0.7 - breath * 0.6 + landKick * 0.15 + wr * 0.12 + wi * 0.1, 0, -s.Bank * 0.6)

	-- Arms: Z = bahar / upar, X = aage
	local sway = breath * 1.5
	local right = s.Air * 0.5 + sway + wc * (2.55 + 0.25 * math.sin(t * 14)) + ww * (2.3 + 0.3 * math.sin(t * 11))
	local left = s.Air * 0.5 - sway + wc * (2.55 + 0.25 * math.sin(t * 14 + 1))
	local reachRight = wr * 1.1 + wi * 0.9
	local reachLeft = wi * 0.9

	joints.Root.Motor.C0 = joints.Root.C0 * rootOffset
	joints.Waist.Motor.C0 = joints.Waist.C0 * waistOffset
	joints.Neck.Motor.C0 = joints.Neck.C0 * neckOffset
	joints.RightShoulder.Motor.C0 = joints.RightShoulder.C0 * CFrame.Angles(reachRight, 0, right)
	joints.LeftShoulder.Motor.C0 = joints.LeftShoulder.C0 * CFrame.Angles(reachLeft, 0, -left)
end

local function playCustom(name: string): boolean
	local id = Animations.Ids[name]
	if type(id) ~= "string" or id == "" then
		return false
	end
	local s = state
	if not s then
		return false
	end
	if not s.Animator then
		s.Animator = s.Humanoid:FindFirstChildOfClass("Animator")
		if not s.Animator then
			return false
		end
	end
	local track = s.Tracks[name]
	if not track then
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		local ok, loaded = pcall(function()
			return s.Animator:LoadAnimation(anim)
		end)
		if not ok or not loaded then
			return false
		end
		loaded.Priority = Animations.TrackPriority
		track = loaded
		s.Tracks[name] = loaded
	end
	track:Play(0.1)
	return true
end

-- name: "Celebrate" | "Pickup" | "Interact" | "Wave"
function CharacterAnim.Play(name: string)
	if reduced() then
		return
	end
	if playCustom(name) then
		return
	end
	local duration = Animations.Poses[name]
	if duration then
		pulses[name] = { Start = os.clock(), Duration = duration }
	end
end

function CharacterAnim.Init()
	player.CharacterAdded:Connect(function(character)
		task.spawn(bind, character)
	end)
	if player.Character then
		task.spawn(bind, player.Character)
	end
	RunService.RenderStepped:Connect(update)

	-- E dabane par: NPC se baat = haath hilana, baqi = haath aage
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if string.lower(prompt.ActionText) == "talk" then
			CharacterAnim.Play("Wave")
		else
			CharacterAnim.Play("Interact")
		end
	end)

	-- Coin uthane par chhota jhukna
	local collected = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CoinCollected", 15)
	if collected then
		collected.OnClientEvent:Connect(function()
			local now = os.clock()
			if now - lastPickup > 0.4 then
				lastPickup = now
				CharacterAnim.Play("Pickup")
			end
		end)
	end
end

return CharacterAnim
'@
Write-ProjectFile 'src/client/CharacterAnim.luau' $c

# ---------------------------------------------------------------------------------------------
# 3. client/CameraFX.luau : halka shake, zoom, tez chalne par FOV
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- CameraFX (change5): camera effects, bahut halke. Shake Humanoid.CameraOffset se, zoom FieldOfView se.
-- "ReduceMotion" attribute ho to kuch nahi hota. CameraFX.Shake(0..1), CameraFX.Zoom(degrees, negative = andar).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Animations = require(ReplicatedStorage.Shared.Animations)

local CameraFX = {}

local player = Players.LocalPlayer
local cfg = Animations.Camera

local trauma = 0
local kick = 0
local fov = nil
local shaking = false

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

function CameraFX.Shake(amount: number)
	if reduced() then
		return
	end
	trauma = math.min(1, trauma + amount)
end

function CameraFX.Zoom(degrees: number)
	if reduced() then
		return
	end
	kick = degrees
end

function CameraFX.Init()
	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		trauma = math.max(0, trauma - dt * 1.5)
		kick *= math.exp(-dt * 4)
		if math.abs(kick) < 0.05 then
			kick = 0
		end

		if humanoid then
			if trauma > 0.001 then
				local shake = trauma * trauma * cfg.ShakeMax
				local t = os.clock()
				humanoid.CameraOffset = Vector3.new(math.noise(t * 23, 1.5) * 2 * shake, math.noise(t * 29, 7.5) * 2 * shake, 0)
				shaking = true
			elseif shaking then
				humanoid.CameraOffset = Vector3.zero
				shaking = false
			end
		end

		fov = fov or camera.FieldOfView
		local base = 70
		local speedFov = 0
		if root and not reduced() then
			local vel = root.AssemblyLinearVelocity
			local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
			speedFov = math.clamp((speed - 16) / 16, 0, 1) * cfg.SprintFov
		end
		local target = base + speedFov + kick
		fov += (target - fov) * (1 - math.exp(-dt * 6))
		camera.FieldOfView = fov
	end)
end

return CameraFX
'@
Write-ProjectFile 'src/client/CameraFX.luau' $c

# ---------------------------------------------------------------------------------------------
# 4. client/UIMotion.luau : har panel kholte waqt smooth pop / slide
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- UIMotion (change5): "Housefull*" ScreenGui ke bade panels jab khulte hain to smooth pop-in.
-- Purani UIs ko chhue baghair kaam karta hai (Visible badalne par sunta hai).
--   Panel par UIScale nahi hai  -> chhota se bada pop (MotionScale)
--   Panel par UIScale hai (UIKit.Panel / phone fit) -> unka scale nahi chhedta, Position se halka upar slide
-- Buttons ke hover / press / click UIPolish pehle se karta hai, toast / counters / progress bars pehle se animated hain.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Sfx)

local UIMotion = {}

local OPEN_SLIDE = 18 -- pixels
local goals = setmetatable({}, { __mode = "k" })
local running = setmetatable({}, { __mode = "k" })

local function reduced(): boolean
	return Players.LocalPlayer:GetAttribute("ReduceMotion") == true
end

-- Panel jaisa bada frame (poori screen ka overlay nahi)
local function isPanelLike(frame): boolean
	local parent = frame.Parent
	if not parent or not parent:IsA("ScreenGui") then
		return false
	end
	local abs = frame.AbsoluteSize
	local wide = abs.X >= 280 or frame.Size.X.Offset >= 280
	local tall = abs.Y >= 240 or frame.Size.Y.Offset >= 240
	if not (wide and tall) then
		return false
	end
	if frame.Size.X.Scale >= 0.9 and frame.Size.Y.Scale >= 0.9 then
		return false
	end
	return true
end

local function popScale(scale)
	scale.Scale = 0.9
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function slideUp(frame)
	local previous = running[frame]
	if previous then
		previous:Cancel()
		running[frame] = nil
		local old = goals[frame]
		if old then
			frame.Position = old
		end
	end
	local goal = frame.Position
	goals[frame] = goal
	frame.Position = goal + UDim2.fromOffset(0, OPEN_SLIDE)
	local tween = TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal })
	running[frame] = tween
	tween.Completed:Connect(function()
		if running[frame] == tween then
			running[frame] = nil
		end
	end)
	tween:Play()
end

local function onShown(frame)
	if not frame.Visible or reduced() or not isPanelLike(frame) then
		return
	end
	local ours = frame:FindFirstChild("MotionScale")
	if ours then
		popScale(ours)
	elseif frame:FindFirstChildOfClass("UIScale") then
		slideUp(frame)
	else
		local scale = Instance.new("UIScale")
		scale.Name = "MotionScale"
		scale.Parent = frame
		popScale(scale)
	end
	Sfx.Play("Open")
end

local function watch(frame)
	if not frame:IsA("Frame") or frame:GetAttribute("MotionWatched") then
		return
	end
	frame:SetAttribute("MotionWatched", true)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		onShown(frame)
	end)
end

local function watchGui(gui)
	if not gui:IsA("ScreenGui") or string.sub(gui.Name, 1, 9) ~= "Housefull" then
		return
	end
	for _, child in gui:GetChildren() do
		watch(child)
	end
	gui.ChildAdded:Connect(watch)
end

-- Kisi bhi GuiObject par chhota "pop" (dusre modules ke liye)
function UIMotion.Pop(object: GuiObject, from: number?)
	if reduced() then
		return
	end
	local scale = object:FindFirstChild("PopScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PopScale"
		scale.Parent = object
	end
	scale.Scale = from or 0.85
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UIMotion.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, gui in playerGui:GetChildren() do
		watchGui(gui)
	end
	playerGui.ChildAdded:Connect(watchGui)
end

return UIMotion
'@
Write-ProjectFile 'src/client/UIMotion.luau' $c

# ---------------------------------------------------------------------------------------------
# 5. client/RewardFX.luau : coin fly, confetti, level-up, pet reveal, unlock / purchase / upgrade effects
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- RewardFX (change5): inaam aur progress ke effects.
--   Coin uthane par coins HUD ke Coins counter ki taraf udte hain
--   Level up: confetti + ring + halka flash + camera shake/zoom + character Celebrate + pets ka cheer
--   Pet hatch: rarity ke hisaab se reveal (Common chhota ... Legendary flash + confetti + shake)
--   Notify text se effects (Animations.Notify): Purchase, Unlock, Upgrade, Achievement, Rebirth, Reward, Sparkle
-- Sab effects chhote aur limited hain (MAX_LIVE), phone par kam particles.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Theme = require(ReplicatedStorage.Shared.Theme)
local CameraFX = require(script.Parent.CameraFX)
local CharacterAnim = require(script.Parent.CharacterAnim)
local Sfx = require(script.Parent.Sfx)

local RewardFX = {}

local MAX_LIVE = 140
local rng = Random.new()
local player = Players.LocalPlayer
local gui = nil
local live = 0
local lastFly = 0
local lastEffect = {}

local CONFETTI = {
	Theme.Colors.Accent,
	Theme.Colors.Primary,
	Theme.Colors.Success,
	Theme.Colors.Premium,
	Theme.Colors.Secondary,
	Color3.new(1, 1, 1),
}

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

-- Kitne particles bana sakte hain (phone par 60%)
local function budget(n: number): number
	local scale = if UserInputService.TouchEnabled then 0.6 else 1
	n = math.max(1, math.floor(n * scale))
	return math.min(n, math.max(0, MAX_LIVE - live))
end

local function release(object: Instance, delay: number)
	task.delay(delay, function()
		live -= 1
		object:Destroy()
	end)
end

local function dot(pos: UDim2, size: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pos
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = gui
	live += 1
	return f
end

local function charScreen(): UDim2
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if root and camera then
		local v, onScreen = camera:WorldToViewportPoint(root.Position + Vector3.new(0, 2, 0))
		if onScreen then
			return UDim2.fromOffset(v.X, v.Y)
		end
	end
	return UDim2.fromScale(0.5, 0.5)
end

local function burst(origin: UDim2, color: Color3, count: number, radius: number, duration: number)
	if reduced() then
		return
	end
	for i = 1, budget(count) do
		local d = dot(origin, 9, color)
		local angle = (i / count) * math.pi * 2 + rng:NextNumber(-0.35, 0.35)
		local dist = radius * rng:NextNumber(0.6, 1.1)
		TweenService:Create(d, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = origin + UDim2.fromOffset(math.cos(angle) * dist, math.sin(angle) * dist - 12),
			Size = UDim2.fromOffset(3, 3),
			BackgroundTransparency = 1,
		}):Play()
		release(d, duration + 0.1)
	end
end

local function ring(origin: UDim2, color: Color3, maxSize: number)
	if reduced() or live >= MAX_LIVE then
		return
	end
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = origin
	f.Size = UDim2.fromOffset(24, 24)
	f.BackgroundTransparency = 1
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 4
	stroke.Parent = f
	f.Parent = gui
	live += 1
	TweenService:Create(f, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(maxSize, maxSize) }):Play()
	TweenService:Create(stroke, TweenInfo.new(0.6), { Transparency = 1, Thickness = 1 }):Play()
	release(f, 0.7)
end

local function flash(color: Color3, strength: number)
	if reduced() then
		return
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - strength
	f.BorderSizePixel = 0
	f.Parent = gui
	live += 1
	TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	release(f, 0.6)
end

local function confetti(count: number)
	if reduced() then
		return
	end
	for _ = 1, budget(count) do
		local w = rng:NextInteger(6, 11)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = rng:NextNumber(0.05, 0.95)
		f.Position = UDim2.new(x, 0, 0, -20)
		f.Size = UDim2.fromOffset(w, math.floor(w * 1.6))
		f.BackgroundColor3 = CONFETTI[rng:NextInteger(1, #CONFETTI)]
		f.BorderSizePixel = 0
		f.Rotation = rng:NextInteger(0, 180)
		f.Parent = gui
		live += 1
		local duration = rng:NextNumber(1.3, 2.2)
		TweenService:Create(f, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			Position = UDim2.new(math.clamp(x + rng:NextNumber(-0.12, 0.12), 0, 1), 0, 1.05, 0),
			Rotation = f.Rotation + rng:NextInteger(240, 720),
			BackgroundTransparency = 0.4,
		}):Play()
		release(f, duration + 0.1)
	end
end

-- HUD ke Coins counter ki screen position (HudPanel ka pehla TextLabel)
local function coinTarget(): UDim2
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("HousefullHudPanel")
	local panel = hud and hud:FindFirstChild("HudPanel")
	local label = panel and panel:FindFirstChildOfClass("TextLabel")
	if label then
		local p = label.AbsolutePosition + Vector2.new(24, label.AbsoluteSize.Y / 2)
		local inset = if hud.IgnoreGuiInset then Vector2.zero else GuiService:GetGuiInset()
		return UDim2.fromOffset(p.X + inset.X, p.Y + inset.Y)
	end
	return UDim2.new(1, -100, 1, -120)
end

local function coinFly(start: UDim2, count: number)
	if reduced() then
		return
	end
	local now = os.clock()
	if now - lastFly < 0.08 or live > 60 then
		return
	end
	lastFly = now
	local target = coinTarget()
	for i = 1, budget(count) do
		local c = dot(start, 14, Theme.Colors.Accent)
		local scatter = start + UDim2.fromOffset(rng:NextInteger(-30, 30), rng:NextInteger(-40, -5))
		TweenService:Create(c, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = scatter }):Play()
		local wait = 0.15 + (i - 1) * 0.06
		task.delay(wait, function()
			if c.Parent then
				TweenService:Create(c, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = target,
					Size = UDim2.fromOffset(8, 8),
				}):Play()
			end
		end)
		release(c, wait + 0.6)
	end
end

-- Sound ki seedhi (pitch badhta hai): asli sound ke bina bhi "jeet" jaisa lagta hai
local function arp(name: string, steps)
	for i, boost in steps do
		task.delay((i - 1) * 0.08, function()
			Sfx.Play(name, boost)
		end)
	end
end

local function celebrate()
	CharacterAnim.Play("Celebrate")
	player:SetAttribute("PetCheer", os.clock()) -- PetUI pets ko uchalta hai
end

-- ---------------------------------------------------------------- Effects
local Effects = {}

function Effects.Sparkle()
	Sfx.Play("Unlock", -0.1)
	burst(charScreen(), Theme.Colors.Accent, 10, 55, 0.6)
end

function Effects.Purchase()
	Sfx.Play("Purchase")
	local o = charScreen()
	burst(o, Theme.Colors.Accent, 12, 60, 0.6)
	ring(o, Theme.Colors.Accent, 110)
end

function Effects.Reward()
	Sfx.Play("Claim")
	local o = charScreen()
	burst(o, Theme.Colors.Success, 10, 55, 0.6)
	coinFly(o, 3)
end

function Effects.Unlock()
	arp("Unlock", { 0, 0.25, 0.5 })
	local o = UDim2.fromScale(0.5, 0.45)
	ring(o, Theme.Colors.Primary, 260)
	burst(o, Theme.Colors.Primary, 16, 120, 0.7)
	CameraFX.Zoom(-4)
end

function Effects.Achievement()
	arp("Unlock", { 0, 0.2, 0.4, 0.6 })
	confetti(40)
	celebrate()
end

function Effects.Upgrade()
	arp("Unlock", { 0, 0.2, 0.4, 0.6 })
	confetti(50)
	CameraFX.Shake(0.25)
	CameraFX.Zoom(-5)
	celebrate()
end

function Effects.Rebirth()
	arp("LevelUp", { 0, 0.2, 0.4, 0.6, 0.8 })
	flash(Color3.new(1, 1, 1), 0.6)
	ring(UDim2.fromScale(0.5, 0.5), Theme.Colors.Premium, 340)
	confetti(90)
	CameraFX.Shake(0.4)
	CameraFX.Zoom(-8)
	celebrate()
end

function Effects.LevelUp()
	arp("LevelUp", { 0, 0.26, 0.5 })
	ring(charScreen(), Theme.Colors.Accent, 200)
	flash(Theme.Colors.Accent, 0.35)
	confetti(60)
	CameraFX.Shake(0.3)
	CameraFX.Zoom(-6)
	celebrate()
end

-- rarity: "Common" | "Uncommon" | "Rare" | "Legendary"
function Effects.Hatch(rarity: string, color: Color3)
	local o = UDim2.fromScale(0.5, 0.5)
	if rarity == "Legendary" then
		arp("LevelUp", { 0, 0.15, 0.3, 0.5, 0.75 })
		flash(color, 0.5)
		ring(o, color, 360)
		confetti(90)
		CameraFX.Shake(0.35)
		CameraFX.Zoom(-7)
		celebrate()
	elseif rarity == "Rare" then
		arp("Unlock", { 0, 0.25, 0.5 })
		ring(o, color, 280)
		burst(o, color, 18, 140, 0.7)
		confetti(20)
		CameraFX.Zoom(-4)
	elseif rarity == "Uncommon" then
		Sfx.Play("Reward")
		ring(o, color, 200)
		burst(o, color, 14, 110, 0.6)
	else
		Sfx.Play("Pop")
		burst(o, color, 10, 90, 0.6)
	end
end

local function onNotify(text)
	if type(text) ~= "string" then
		return
	end
	for _, rule in Animations.Notify do
		if string.find(text, rule[1]) then
			local name = rule[2]
			local now = os.clock()
			if now - (lastEffect[name] or 0) > 0.6 then
				lastEffect[name] = now
				local fn = Effects[name]
				if fn then
					fn()
				end
			end
			return
		end
	end
end

function RewardFX.Play(name: string, ...)
	local fn = Effects[name]
	if fn then
		fn(...)
	end
end

function RewardFX.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "HousefullReward"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 9
	gui.Parent = player:WaitForChild("PlayerGui")

	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	task.spawn(function()
		local collected = remotes:WaitForChild("CoinCollected", 15)
		if collected then
			collected.OnClientEvent:Connect(function(_amount, position)
				local camera = workspace.CurrentCamera
				if camera and typeof(position) == "Vector3" then
					local v, onScreen = camera:WorldToViewportPoint(position)
					if onScreen then
						coinFly(UDim2.fromOffset(v.X, v.Y), 2)
					end
				end
			end)
		end
	end)

	task.spawn(function()
		local levelUp = remotes:WaitForChild("LevelUp", 15)
		if levelUp then
			levelUp.OnClientEvent:Connect(function()
				Effects.LevelUp()
			end)
		end
	end)

	task.spawn(function()
		local hatched = remotes:WaitForChild("PetHatched", 15)
		if hatched then
			hatched.OnClientEvent:Connect(function(petId)
				local def = Pets.Defs[petId]
				local rarity = def and Pets.Rarities[def.Rarity]
				if def and rarity then
					Effects.Hatch(def.Rarity, rarity.Color)
				end
			end)
		end
	end)

	task.spawn(function()
		local notify = remotes:WaitForChild("Notify", 15)
		if notify then
			notify.OnClientEvent:Connect(onNotify)
		end
	end)
end

return RewardFX
'@
Write-ProjectFile 'src/client/RewardFX.luau' $c

# ---------------------------------------------------------------------------------------------
# 6. client/WorldAnim.luau : trees, fountain, pond, gear, lamps, stars, NPC, clouds, rain
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- WorldAnim (change5): duniya ko zinda banata hai. Sab sirf is player ke screen par (client-side), server par kuch nahi.
--   Trees hawa me jhoolte hain | Fountain uchhalta + paani ke chheente | Pond chamakta hai | Giant Gear ghoomta hai
--   Lamps raat me jalte hain (Lighting.ClockTime) | Stars dhadakte hain | NPC saans lete, player ki taraf mudte, E par haath hilate hain
--   Badal tairte hain | Baarish (Workspace attribute "Weather" = "Rain", AmbientService badalta hai)
-- Door ki cheezein (camera se bahut door) animate nahi hoti: performance.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)

local WorldAnim = {}

local cfg = Animations.World
local rng = Random.new()

local trees = {}
local ponds = {}
local gearParts = {}
local gearCenter = nil
local lamps = {}
local stars = {}
local npcs = {}
local clouds = {}
local fountain = nil
local rainPart = nil
local rainEmitter = nil

-- ---------------------------------------------------------------- Setup
local function setupFountain(part: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = if UserInputService.TouchEnabled then 14 else 24
	emitter.Lifetime = NumberRange.new(0.8, 1.2)
	emitter.Speed = NumberRange.new(8, 12)
	emitter.SpreadAngle = Vector2.new(22, 22)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -26, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(190, 230, 255))
	emitter.LightEmission = 0.5
	emitter.Parent = part
	fountain = { Part = part, Base = part.CFrame, Size = part.Size }
end

local function registerNpc(model: Model)
	if npcs[model] then
		return
	end
	local names = { "Torso", "Head", "ArmL", "ArmR", "LegL", "LegR" }
	local parts = {}
	for _, name in names do
		local part = model:FindFirstChild(name)
		if not (part and part:IsA("BasePart")) then
			return
		end
		parts[name] = { Part = part, Base = part.CFrame }
	end
	local torsoCf = parts.Torso.Base
	local look = torsoCf.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude < 0.01 then
		return
	end
	npcs[model] = {
		Parts = parts,
		Pivot = torsoCf.Position - Vector3.new(0, 3, 0),
		Forward = forward.Unit,
		Phase = torsoCf.X * 0.13 + torsoCf.Z * 0.07,
		Yaw = 0,
		Wave = 0,
		WaveUntil = 0,
	}
end

local function register(inst: Instance)
	if inst:IsA("BasePart") then
		local n = inst.Name
		if n == "Leaves" then
			local base = inst.CFrame
			table.insert(trees, {
				Part = inst,
				Base = base,
				Pivot = base.Position - Vector3.new(0, 6, 0),
				Phase = base.X * 0.07 + base.Z * 0.05,
			})
		elseif n == "FountainWater" then
			setupFountain(inst)
		elseif n == "Pond" then
			table.insert(ponds, { Part = inst, Base = inst.Transparency, Phase = inst.Position.X * 0.1 })
		elseif n == "GearWheel" or n == "GearTooth" or n == "GearHub" then
			table.insert(gearParts, { Part = inst, Base = inst.CFrame })
			if n == "GearWheel" then
				gearCenter = inst.Position
			end
		elseif n == "LampBulb" then
			table.insert(lamps, { Part = inst, Phase = inst.Position.X * 0.3 + inst.Position.Z * 0.2 })
		elseif string.sub(n, 1, 5) == "Star_" then
			table.insert(stars, { Part = inst, Size = inst.Size, Phase = inst.Position.X * 0.2 + inst.Position.Z * 0.1 })
		end
	elseif inst:IsA("Model") and string.sub(inst.Name, 1, 4) == "Npc_" then
		task.delay(0.5, function()
			if inst.Parent then
				registerNpc(inst)
			end
		end)
	end
end

local function buildClouds()
	local folder = Instance.new("Folder")
	folder.Name = "LocalClouds"
	folder.Parent = workspace
	for _ = 1, cfg.CloudCount do
		local model = Instance.new("Model")
		model.Name = "Cloud"
		local x = rng:NextNumber(-440, 440)
		local y = rng:NextNumber(150, 190)
		local z = rng:NextNumber(-300, 420)
		local puffs = rng:NextInteger(3, 5)
		for j = 1, puffs do
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.one * rng:NextNumber(18, 34)
			p.Position = Vector3.new(x + (j - 1) * 14 - puffs * 7, y + rng:NextNumber(-3, 3), z + rng:NextNumber(-8, 8))
			p.Color = Color3.new(1, 1, 1)
			p.Material = Enum.Material.SmoothPlastic
			p.Transparency = 0.15
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Parent = model
		end
		model.Parent = folder
		table.insert(clouds, { Model = model, Speed = cfg.CloudSpeed * rng:NextNumber(0.7, 1.3) })
	end
end

local function buildRain()
	rainPart = Instance.new("Part")
	rainPart.Name = "LocalRain"
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.CanQuery = false
	rainPart.CanTouch = false
	rainPart.CastShadow = false
	rainPart.Transparency = 1
	rainPart.Size = Vector3.new(70, 1, 70)
	rainPart.Parent = workspace

	rainEmitter = Instance.new("ParticleEmitter")
	rainEmitter.Rate = 0
	rainEmitter.Lifetime = NumberRange.new(0.5, 0.65)
	rainEmitter.Speed = NumberRange.new(70, 80)
	rainEmitter.EmissionDirection = Enum.NormalId.Bottom
	rainEmitter.SpreadAngle = Vector2.new(4, 4)
	rainEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	rainEmitter.Size = NumberSequence.new(0.18)
	rainEmitter.Transparency = NumberSequence.new(0.45)
	rainEmitter.Color = ColorSequence.new(Color3.fromRGB(190, 210, 235))
	rainEmitter.LightEmission = 0.2
	rainEmitter.Parent = rainPart
end

-- ---------------------------------------------------------------- Update
local function update(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	local camPos = camera.CFrame.Position
	local clock = Lighting.ClockTime

	-- Trees
	local sway = cfg.TreeSway
	for i = #trees, 1, -1 do
		local e = trees[i]
		if not e.Part.Parent then
			table.remove(trees, i)
		elseif (e.Base.Position - camPos).Magnitude < 220 then
			local sx = math.sin(t * 0.7 + e.Phase * 1.3) * sway * 0.6
			local sz = math.sin(t * 0.9 + e.Phase) * sway
			e.Part.CFrame = CFrame.new(e.Pivot) * CFrame.Angles(sx, 0, sz) * CFrame.new(-e.Pivot) * e.Base
		end
	end

	-- Fountain + Pond
	if fountain and fountain.Part.Parent then
		fountain.Part.CFrame = fountain.Base * CFrame.new(0, math.sin(t * 2) * 0.35, 0)
		fountain.Part.Size = fountain.Size * (1 + math.sin(t * 3) * 0.05)
	end
	for _, e in ponds do
		if e.Part.Parent then
			e.Part.Transparency = e.Base + math.sin(t * 1.3 + e.Phase) * 0.05
		end
	end

	-- Giant Gear
	if gearCenter then
		local center = CFrame.new(gearCenter)
		local spin = center * CFrame.Angles(0, 0, t * cfg.GearSpeed)
		local inverse = center:Inverse()
		for _, e in gearParts do
			if e.Part.Parent then
				e.Part.CFrame = spin * (inverse * e.Base)
			end
		end
	end

	-- Lamps: raat me roshan
	local night = math.clamp((math.abs(clock - 12) - 5.5) / 1.5, 0, 1)
	for i = #lamps, 1, -1 do
		local e = lamps[i]
		if not e.Part.Parent then
			table.remove(lamps, i)
		else
			e.Part.Transparency = 0.25 * (1 - night) + math.sin(t * 2 + e.Phase) * 0.04
			local near = (e.Part.Position - camPos).Magnitude < 90
			if night > 0.15 and near then
				if not e.Light then
					local light = Instance.new("PointLight")
					light.Range = 16
					light.Color = e.Part.Color
					light.Brightness = 0
					light.Parent = e.Part
					e.Light = light
				end
				e.Light.Enabled = true
				e.Light.Brightness = night * (1.2 + math.sin(t * 3 + e.Phase) * 0.1)
			elseif e.Light then
				e.Light.Enabled = false
			end
		end
	end

	-- Stars (collectible) dhadakte hain
	for i = #stars, 1, -1 do
		local e = stars[i]
		if not e.Part.Parent then
			table.remove(stars, i)
		elseif (e.Part.Position - camPos).Magnitude < 200 then
			local pulse = math.sin(t * 3 + e.Phase)
			e.Part.Size = e.Size * (1 + pulse * 0.06)
			local light = e.Light or e.Part:FindFirstChildOfClass("PointLight")
			if light then
				e.Light = light
				light.Brightness = 1 + pulse * 0.4
			end
		end
	end

	-- NPCs
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local rootPos = root and root.Position
	for model, n in npcs do
		if not model.Parent then
			npcs[model] = nil
		elseif (n.Pivot - camPos).Magnitude < cfg.NpcCullDistance then
			local targetYaw = 0
			if rootPos then
				local d = Vector3.new(rootPos.X - n.Pivot.X, 0, rootPos.Z - n.Pivot.Z)
				if d.Magnitude < 22 and d.Magnitude > 0.1 then
					targetYaw = math.clamp(math.atan2(n.Forward:Cross(d).Y, n.Forward:Dot(d)), -1.2, 1.2)
				end
			end
			n.Yaw += (targetYaw - n.Yaw) * (1 - math.exp(-dt * 4))
			n.Wave += ((if t < n.WaveUntil then 1 else 0) - n.Wave) * (1 - math.exp(-dt * 8))

			local turn = CFrame.new(n.Pivot) * CFrame.Angles(0, n.Yaw, 0) * CFrame.new(-n.Pivot)
			local ph = n.Phase
			local breath = math.sin(t * 1.7 + ph)
			local p = n.Parts

			p.LegL.Part.CFrame = turn * p.LegL.Base
			p.LegR.Part.CFrame = turn * p.LegR.Base
			p.Torso.Part.CFrame = turn * p.Torso.Base * CFrame.new(0, breath * 0.04, 0)
			p.Head.Part.CFrame = turn * p.Head.Base * CFrame.new(0, breath * 0.06 + n.Wave * math.sin(t * 6) * 0.05, 0)

			local swayL = math.sin(t * 1.7 + ph + 1) * 0.05
			local outL = -(0.03 + math.sin(t * 1.3 + ph) * 0.02)
			p.ArmL.Part.CFrame = turn
				* p.ArmL.Base
				* CFrame.new(0, 1 + breath * 0.04, 0)
				* CFrame.Angles(swayL, 0, outL)
				* CFrame.new(0, -1, 0)
			local swayR = math.sin(t * 1.7 + ph + 2) * 0.05
			local outR = (0.03 + math.sin(t * 1.3 + ph + 1) * 0.02) * (1 - n.Wave) + n.Wave * (2.3 + math.sin(t * 12) * 0.3)
			p.ArmR.Part.CFrame = turn
				* p.ArmR.Base
				* CFrame.new(0, 1 + breath * 0.04, 0)
				* CFrame.Angles(swayR * (1 - n.Wave), 0, outR)
				* CFrame.new(0, -1, 0)
		end
	end

	-- Clouds
	for _, c in clouds do
		local pivot = c.Model:GetPivot()
		local moved = pivot + Vector3.new(c.Speed * dt, 0, 0)
		if moved.Position.X > 460 then
			moved = moved - Vector3.new(920, 0, 0)
		end
		c.Model:PivotTo(moved)
	end

	-- Rain
	if rainPart and rainEmitter then
		local raining = workspace:GetAttribute("Weather") == "Rain"
		rainEmitter.Rate = if raining then (if UserInputService.TouchEnabled then 80 else 150) else 0
		rainPart.Position = camPos + Vector3.new(0, 38, 0)
	end
end

function WorldAnim.Init()
	local world = workspace:WaitForChild("World", 30)
	if not world then
		return
	end
	for _, d in world:GetDescendants() do
		register(d)
	end
	world.DescendantAdded:Connect(register)

	buildClouds()
	buildRain()

	-- NPC se baat (E): haath hilata hai
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local model = prompt.Parent and prompt.Parent.Parent
		local n = model and npcs[model]
		if n then
			n.WaveUntil = os.clock() + 1.6
		end
	end)

	RunService.RenderStepped:Connect(update)
end

return WorldAnim
'@
Write-ProjectFile 'src/client/WorldAnim.luau' $c

# ---------------------------------------------------------------------------------------------
# 7. client/PlaceFX.luau : furniture rakhne par pop + dhool, uthane / bechne par upar ud kar ghaib
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- PlaceFX (change5): furniture ke liye animation (sirf is player ki screen par).
--   Naya furniture rakhne par: chhota se poora size (overshoot ke saath) + dhool ka gubaar
--   Pick up / Sell / Move par: furniture ka bhoot upar uthta, chhota hota aur ghaib hota hai
-- Join ke pehle 8 second (house restore) me pop nahi hota, taake saara ghar ek saath na uchhle.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PlaceFX = {}

local startClock = os.clock()
local ghosts = 0

local function reduced(): boolean
	return Players.LocalPlayer:GetAttribute("ReduceMotion") == true
end

local function isFurniture(inst: Instance): boolean
	return inst:IsA("Model")
		and inst:GetAttribute("Id") ~= nil
		and inst:GetAttribute("X") ~= nil
		and inst.Parent ~= nil
		and inst.Parent.Name == "Furniture"
end

local function easeOutBack(f: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (f - 1) ^ 3 + c1 * (f - 1) ^ 2
end

local function dust(model: Model)
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not root then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, -root.Size.Y / 2, 0)
	attachment.Parent = root
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Speed = NumberRange.new(6, 10)
	emitter.SpreadAngle = Vector2.new(80, 80)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -4, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.4) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(230, 225, 215))
	emitter.Parent = attachment
	emitter:Emit(if UserInputService.TouchEnabled then 6 else 10)
	Debris:AddItem(attachment, 1.2)
end

local function popIn(model: Model)
	local scale0 = model:GetScale()
	pcall(function()
		model:ScaleTo(scale0 * 0.2)
	end)
	local started = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if not model.Parent then
			connection:Disconnect()
			return
		end
		local f = math.clamp((os.clock() - started) / 0.4, 0, 1)
		pcall(function()
			model:ScaleTo(scale0 * (0.2 + 0.8 * easeOutBack(f)))
		end)
		if f >= 1 then
			pcall(function()
				model:ScaleTo(scale0)
			end)
			connection:Disconnect()
		end
	end)
	dust(model)
end

local function ghost(inst: Model)
	if ghosts >= 6 then
		return
	end
	local camera = workspace.CurrentCamera
	if camera and (inst:GetPivot().Position - camera.CFrame.Position).Magnitude > 220 then
		return
	end
	local ok, clone = pcall(function()
		return inst:Clone()
	end)
	if not ok or not clone then
		return
	end
	ghosts += 1
	task.defer(function()
		for _, d in clone:GetDescendants() do
			if d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
				d:Destroy()
			end
		end
		clone.Parent = workspace
		local start = clone:GetPivot()
		local scale0 = clone:GetScale()
		local started = os.clock()
		local connection
		connection = RunService.RenderStepped:Connect(function()
			local f = math.clamp((os.clock() - started) / 0.3, 0, 1)
			local e = f * f
			pcall(function()
				clone:PivotTo(start * CFrame.new(0, 3 * e, 0))
				clone:ScaleTo(math.max(0.02, scale0 * (1 - 0.95 * e)))
			end)
			if f >= 1 then
				connection:Disconnect()
				clone:Destroy()
				ghosts -= 1
			end
		end)
	end)
end

function PlaceFX.Init()
	workspace.DescendantAdded:Connect(function(inst)
		if reduced() or os.clock() - startClock < 8 then
			return
		end
		if isFurniture(inst) then
			task.defer(function()
				if inst.Parent then
					popIn(inst)
				end
			end)
		end
	end)

	workspace.DescendantRemoving:Connect(function(inst)
		if reduced() then
			return
		end
		if isFurniture(inst) then
			ghost(inst)
		end
	end)
end

return PlaceFX
'@
Write-ProjectFile 'src/client/PlaceFX.luau' $c

# ---------------------------------------------------------------------------------------------
# 8. server/Services/AmbientService.luau : din raat + baarish
# ---------------------------------------------------------------------------------------------
$c = @'
--!nonstrict
-- AmbientService (change5): din-raat ka chakkar (1 din = Animations.Day.LengthSeconds) aur kabhi kabhi halki baarish.
-- Lighting ki roshni / rang din ke hisaab se badalte hain. Baarish ka sirf attribute (Workspace "Weather") set hota hai,
-- barish ke particles aur lamps WorldAnim (client) banata hai. Animations.Day / Animations.Weather me Enabled = false se band.
-- LightingService.Init() ke BAAD chalao.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Animations = require(ReplicatedStorage.Shared.Animations)

local AmbientService = {}

local rng = Random.new()
local rainLevel = 0

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- 0 raat ... 1 dopahar
local function daylight(clock: number): number
	return math.clamp(math.sin((clock - 6) / 12 * math.pi), 0, 1)
end

-- subah aur shaam ke waqt halki sunehri roshni
local function warmth(clock: number): number
	local a = math.clamp(1 - math.abs(clock - 6.5) / 1.5, 0, 1)
	local b = math.clamp(1 - math.abs(clock - 17.5) / 1.5, 0, 1)
	return math.max(a, b)
end

local function apply(clock: number)
	local d = daylight(clock)
	Lighting.ClockTime = clock
	Lighting.Brightness = lerp(0.8, 2.9, math.sqrt(d)) * (1 - 0.3 * rainLevel)
	Lighting.Ambient = Color3.fromRGB(45, 50, 80):Lerp(Color3.fromRGB(90, 90, 100), d)
	Lighting.OutdoorAmbient = Color3.fromRGB(55, 60, 95):Lerp(Color3.fromRGB(120, 125, 140), d)

	local grade = Lighting:FindFirstChild("ColorGrade")
	if grade and grade:IsA("ColorCorrectionEffect") then
		grade.TintColor = Color3.new(1, 1, 1)
			:Lerp(Color3.fromRGB(255, 205, 165), warmth(clock) * 0.55)
			:Lerp(Color3.fromRGB(205, 215, 235), rainLevel * 0.5)
	end
	local atmosphere = Lighting:FindFirstChild("Atmosphere")
	if atmosphere and atmosphere:IsA("Atmosphere") then
		atmosphere.Density = lerp(0.25, 0.42, rainLevel)
	end
end

function AmbientService.Init()
	local day = Animations.Day
	local weather = Animations.Weather
	Workspace:SetAttribute("Weather", "Clear")
	if not day.Enabled and not weather.Enabled then
		return
	end

	local clock = day.StartHour
	local raining = false
	local rainUntil = 0
	local nextRain = os.clock() + weather.FirstGap

	task.spawn(function()
		while true do
			task.wait(1)
			if day.Enabled then
				clock = (clock + 24 / day.LengthSeconds) % 24
			end
			local now = os.clock()
			if weather.Enabled then
				if not raining and now >= nextRain then
					raining = true
					rainUntil = now + rng:NextNumber(weather.MinLength, weather.MaxLength)
					Workspace:SetAttribute("Weather", "Rain")
				elseif raining and now >= rainUntil then
					raining = false
					nextRain = now + rng:NextNumber(weather.MinGap, weather.MaxGap)
					Workspace:SetAttribute("Weather", "Clear")
				end
			end
			rainLevel += math.clamp((if raining then 1 else 0) - rainLevel, -0.1, 0.1)
			apply(clock)
		end
	end)
end

return AmbientService
'@
Write-ProjectFile 'src/server/Services/AmbientService.luau' $c

# ---------------------------------------------------------------------------------------------
# 9. Maujooda files me chhote badlaav
# ---------------------------------------------------------------------------------------------

# 9a. Client entry: naye modules chalao (har module alag aur pcall me: ek fail ho to baaki aur game chalta rahe)
$e = @()
$o = @'
print(`[{Config.GameName}] Client started v{Config.Version}`)
'@
$n = @'
-- Animation system (change5): character, camera, UI, rewards, world, furniture. Sab sirf visual (client-side).
-- Har module alag thread + pcall me: ek me galti ho to baaki aur game chalta rahe (Output me [Animation] warning aati hai).
for _, moduleName in { "CharacterAnim", "CameraFX", "UIMotion", "RewardFX", "WorldAnim", "PlaceFX" } do
	task.spawn(function()
		local ok, module = pcall(require, script.Parent[moduleName])
		if not ok or type(module) ~= "table" or not module.Init then
			warn(`[Animation] {moduleName} load nahi hua: {module}`)
			return
		end
		local ok2, err = pcall(module.Init)
		if not ok2 then
			warn(`[Animation] {moduleName}.Init fail: {err}`)
		end
	end)
end

print(`[{Config.GameName}] Client started v{Config.Version}`)
'@
$e += @{ Label = 'client animation init'; Done = 'Animation system (change5)'; Old = $o; New = $n }
Patch-ProjectFile 'src/client/Main.client.luau' $e

# 9b. Server entry: din raat + baarish (LightingService ke baad)
$e = @()
$o = @'
LightingService.Init()
DataService.Init()
'@
$n = @'
LightingService.Init()
local AmbientService = require(script.Parent.Services.AmbientService)
AmbientService.Init() -- din raat + baarish (change5); LightingService ke BAAD
DataService.Init()
'@
$e += @{ Label = 'AmbientService init'; Done = 'AmbientService.Init()'; Old = $o; New = $n }
Patch-ProjectFile 'src/server/Main.server.luau' $e

# 9c. Sfx: animation ke naye sounds (abhi CLICK ke pitch variants; asli sound ke liye id badlo)
$e = @()
$o = @'
Close = { id = CLICK, volume = 0.25, pitch = 0.9 },
'@
$n = @'
Close = { id = CLICK, volume = 0.25, pitch = 0.9 },
	-- change5: animation sounds
	LevelUp = { id = CLICK, volume = 0.55, pitch = 1.2 },
	Pop = { id = CLICK, volume = 0.3, pitch = 1.5 },
	Whoosh = { id = CLICK, volume = 0.2, pitch = 0.5 },
	Thud = { id = CLICK, volume = 0.3, pitch = 0.45 },
'@
$e += @{ Label = 'new sounds'; Done = 'LevelUp = { id'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
Patch-ProjectFile 'src/client/Sfx.luau' $e

# 9d. Pets: chalte waqt tez bob, owner kooday to hop, level-up / reveal par chakkar
$e = @()
$o = @'
local bob = math.sin(t * 3 + entry.Seed) * 0.35
'@
$n = @'
-- PetMotion (change5): chalte waqt tez bob, owner kooday to hop, celebrate par chakkar
				local vel = root.AssemblyLinearVelocity
				local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
				entry.Move = (entry.Move or 0) + (math.clamp(speed / 12, 0, 1) - (entry.Move or 0)) * math.clamp(dt * 8, 0, 1)
				local bobWave = math.sin(t * (3 + entry.Move * 7) + entry.Seed)
				local bob = bobWave * (0.12 + entry.Move * 0.3)
				local tilt = bobWave * 0.08 * entry.Move
				local hop = 0
				if vel.Y > 6 and (entry.HopT == nil or entry.HopT >= 1) then
					entry.HopT = 0
				end
				if entry.HopT and entry.HopT < 1 then
					entry.HopT = math.min(1, entry.HopT + dt * 2.2)
					hop += math.sin(entry.HopT * math.pi) * 1.5
				end
				local spin = 0
				local cheerAge = os.clock() - (p:GetAttribute("PetCheer") or -10)
				if cheerAge >= 0 and cheerAge < 1.4 then
					hop += math.abs(math.sin(cheerAge * 9)) * 1.0
					spin = (cheerAge / 1.4) * math.pi * 4
				end
'@
$e += @{ Label = 'pet motion vars'; Done = 'PetMotion (change5)'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
$o = @'
local target = root.CFrame * CFrame.new(3, 0.2 + bob, 3)
'@
$n = @'
local target = root.CFrame * CFrame.new(3, 0.2 + bob + hop, 3) * CFrame.Angles(tilt, spin, 0)
'@
$e += @{ Label = 'pet target'; Done = '* CFrame.Angles(tilt, spin, 0)'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
Patch-ProjectFile 'src/client/PetUI.luau' $e

# 9e. Version
Replace-Text 'src/shared/Config.luau' 'Version = "0.51.0"' 'Version = "0.52.0"' 'version bump'

# 9f. Docs
$e = @()
$o = @'
| 49 | - | Ideas:
'@
$n = @'
| 49 | change5.ps1 | Animation system: character poses, camera FX, panel pop-in, reward FX, world life, furniture pop, pets, day/night, rain |
| 50 | - | Ideas:
'@
$e += @{ Label = 'game design row'; Done = 'Animation system: character poses'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
Patch-ProjectFile 'docs/GAME_DESIGN.md' $e

Write-Host ""
Ok "change5 complete: Animation system installed. Rojo sync karke Play dabao."
Info "Settings: src/shared/Animations.luau (animation IDs, speeds, day length, weather). Band karne ke liye Day / Weather ka Enabled = false."
Info "Accessibility: Player attribute ReduceMotion = true se shake / zoom / flash / confetti / poses band."