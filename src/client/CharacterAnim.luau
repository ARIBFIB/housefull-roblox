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

-- change57: CharacterMove in values ko likhta hai (0..1): jhukna, slide, saaman uthana, idhar-udhar dekhna, angdai
CharacterAnim.Extra = { Crouch = 0, Slide = 0, Carry = 0, Look = 0, Stretch = 0 }
local extra = CharacterAnim.Extra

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
	local wk = weightOf("Work")
	local swing = math.abs(math.sin(t * 12)) -- Work: kaam ka jhoola
	local hop = wc * 0.45 * math.abs(math.sin(t * 9))

	-- Body
	local rootOffset = CFrame.new(0, hop - landKick * cfg.LandDip - extra.Crouch * 0.5 - extra.Slide * 0.45, 0)
	local waistOffset = CFrame.new(0, breath * 4, 0)
		* CFrame.Angles(-s.Lean + breath - landKick * 0.25 - wr * 0.12 - wi * 0.1 - wk * 0.22 * swing - extra.Crouch * 0.3 + extra.Slide * 0.5 + extra.Stretch * 0.12, 0, s.Bank)
	local neckOffset = CFrame.Angles(s.Lean * 0.7 - breath * 0.6 + landKick * 0.15 + wr * 0.12 + wi * 0.1 + wk * 0.1 * swing + extra.Crouch * 0.2 - extra.Slide * 0.3, extra.Look, -s.Bank * 0.6)

	-- Arms: Z = bahar / upar, X = aage
	local sway = breath * 1.5
	local right = s.Air * 0.5 + sway + extra.Stretch * 2.4 + wc * (2.55 + 0.25 * math.sin(t * 14)) + ww * (2.3 + 0.3 * math.sin(t * 11))
	local left = s.Air * 0.5 - sway + extra.Stretch * 2.3 + wc * (2.55 + 0.25 * math.sin(t * 14 + 1))
	local reachRight = wr * 1.1 + wi * 0.9 + wk * (0.2 + 2.0 * swing) + extra.Carry * 1.3
	local reachLeft = wi * 0.9 + wk * (0.1 + 1.2 * swing) + extra.Carry * 1.25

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
