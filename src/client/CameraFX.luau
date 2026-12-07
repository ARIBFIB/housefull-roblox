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
