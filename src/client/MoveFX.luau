--!nonstrict
-- MoveFX (change2): paon ke neeche dhool. Kooday par puff, girne par bada puff, daudte waqt chhote puff.
-- Rang zameen ke material se aata hai (barf = safed, ret = sunehri). Sirf is player ki screen par.
-- Settings: Animations.Dust. "ReduceMotion" attribute ho to kuch nahi hota.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local Sfx = require(script.Parent.Sfx)

local MoveFX = {}

local player = Players.LocalPlayer
local cfg = Animations.Dust

local FLOOR_COLORS = {
	[Enum.Material.Snow] = Color3.fromRGB(245, 248, 255),
	[Enum.Material.Ice] = Color3.fromRGB(215, 235, 255),
	[Enum.Material.Sand] = Color3.fromRGB(226, 196, 140),
	[Enum.Material.Sandstone] = Color3.fromRGB(226, 196, 140),
	[Enum.Material.Grass] = Color3.fromRGB(165, 200, 130),
	[Enum.Material.Slate] = Color3.fromRGB(150, 145, 175),
	[Enum.Material.WoodPlanks] = Color3.fromRGB(210, 190, 160),
}
local DEFAULT_COLOR = Color3.fromRGB(220, 215, 205)

local state = nil

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function amount(n: number): number
	return math.max(1, math.floor(n * (player:GetAttribute("AnimQuality") or (if UserInputService.TouchEnabled then 0.6 else 1))))
end

local function emit(s, count: number, speedBoost: number?)
	if reduced() or not s.Emitter.Parent then
		return
	end
	s.Emitter.Color = ColorSequence.new(FLOOR_COLORS[s.Humanoid.FloorMaterial] or DEFAULT_COLOR)
	local boost = speedBoost or 1
	s.Emitter.Speed = NumberRange.new(3 * boost, 6 * boost)
	s.Emitter:Emit(amount(count))
end

local function bind(character: Model)
	state = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root then
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "MoveDustAttachment"
	attachment.Position = Vector3.new(0, -(root.Size.Y / 2 + humanoid.HipHeight), 0)
	attachment.Parent = root

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "MoveDust"
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.35, 0.6)
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(70, 70)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -3, 0)
	emitter.Drag = 2
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.1) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	emitter.Parent = attachment

	local s = {
		Character = character,
		Humanoid = humanoid,
		Root = root,
		Emitter = emitter,
		LastStep = 0,
		MaxFall = 0,
	}

	humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			emit(s, cfg.JumpPuff)
			if not reduced() then
				Sfx.Play("Whoosh", 0.15)
			end
		elseif new == Enum.HumanoidStateType.Landed then
			local fall = s.MaxFall
			s.MaxFall = 0
			if fall >= cfg.LandMin then
				local f = math.clamp((fall - cfg.LandMin) / 50, 0, 1)
				emit(s, math.floor(cfg.LandPuff * (0.5 + f)), 1 + f)
			end
		end
	end)

	state = s
end

local function update()
	local s = state
	if not s then
		return
	end
	if not s.Character.Parent then
		state = nil
		return
	end
	local vel = s.Root.AssemblyLinearVelocity
	if vel.Y < 0 then
		s.MaxFall = math.max(s.MaxFall, -vel.Y)
	end
	if reduced() or s.Humanoid.Health <= 0 then
		return
	end
	if s.Humanoid.FloorMaterial == Enum.Material.Air then
		return
	end
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	if speed >= cfg.RunSpeed then
		local now = os.clock()
		local gap = cfg.StepGap * (16 / math.max(speed, 16))
		if now - s.LastStep >= gap then
			s.LastStep = now
			emit(s, cfg.StepPuff, 0.7)
		end
	end
end

function MoveFX.Init()
	if not cfg or cfg.Enabled == false then
		return
	end
	player.CharacterAdded:Connect(function(character)
		task.spawn(bind, character)
	end)
	if player.Character then
		task.spawn(bind, player.Character)
	end
	RunService.Heartbeat:Connect(update)
end

return MoveFX
