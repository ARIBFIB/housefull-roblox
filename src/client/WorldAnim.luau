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
