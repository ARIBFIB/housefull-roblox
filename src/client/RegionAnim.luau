--!nonstrict
-- RegionAnim (change2): Region 2 / 3 ki duniya ko zinda banata hai + har zone ka apna mausam. Sab sirf is player ki screen par.
--   Beach: samundar ki lehrein, lighthouse ki ghoomti roshni, umbrellas hawa me halke hilte hain
--   Tech: hologram orb tairta aur chamakta hai, neon strips dhadakte hain
--   Desert: pyramid cap chamakta hai, oasis jhilmilata hai, Cave: crystals saans lete hain, mine cart halka jhoolta hai
--   Resource nodes (Crystal / Gem) halke chamakte hain
--   Mausam (player ke zone ke hisaab se): Snow Peak me barf, Desert me ret ki hawa, Cave me chamakte zarre, Neon District me chingariyan
--   Naye area me jaane par camera ka halka "whoosh" (FOV thoda failta hai)
-- Door ki cheezein (camera se bahut door) animate nahi hoti: performance. Settings: Animations.Region / Animations.Ambience.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local CameraFX = require(script.Parent.CameraFX)
local Sfx = require(script.Parent.Sfx)

local RegionAnim = {}

local player = Players.LocalPlayer
local cfg = Animations.Region
local startClock = os.clock()

-- Part ka naam -> kya animation. Naam World.luau ke Props se aate hain.
local KINDS = {
	Sea = "Sea",
	LighthouseLamp = "Beacon",
	HologramOrb = "Hologram",
	NeonStripA = "Neon",
	NeonStripB = "Neon",
	GreatCrystal = "GreatCrystal",
	Crystal = "Crystal",
	PyramidCap = "Cap",
	OasisWater = "Water",
	UmbrellaTop = "Umbrella",
	MineCart = "Cart",
}
-- Kin parts par roshni (PointLight) lagti hai: range
local LIGHT_RANGE = { Beacon = 40, Hologram = 20, GreatCrystal = 18, Cap = 16, NodeGlow = 9 }

local entries = {}
local ambience = {}
local lastAreaFx = 0

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function register(inst: Instance)
	if not inst:IsA("BasePart") or not inst.Anchored then
		return
	end
	local kind = KINDS[inst.Name]
	if not kind and string.sub(inst.Name, 1, 5) == "Node_" and inst.Material == Enum.Material.Neon then
		kind = "NodeGlow"
	end
	if not kind then
		return
	end
	local p = inst.Position
	table.insert(entries, {
		Part = inst,
		Kind = kind,
		Base = inst.CFrame,
		BaseSize = inst.Size,
		BaseT = inst.Transparency,
		Phase = p.X * 0.11 + p.Z * 0.07,
	})
end

-- ---------------------------------------------------------------- Mausam (zone ke hisaab se)
local function newAmbience(zoneId: string, size: Vector3, build)
	local part = Instance.new("Part")
	part.Name = "LocalAmbience_" .. zoneId
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	build(emitter)
	emitter.Parent = part
	local touch = UserInputService.TouchEnabled
	return { Zone = zoneId, Part = part, Emitter = emitter, Amount = 0, MaxRate = 0, Touch = touch }
end

local function buildAmbience()
	local touch = UserInputService.TouchEnabled
	local conf = Animations.Ambience

	local snow = newAmbience("Snow", Vector3.new(70, 1, 70), function(e)
		e.Lifetime = NumberRange.new(4, 5)
		e.Speed = NumberRange.new(6, 9)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(25, 25)
		e.Acceleration = Vector3.new(3, 0, 1)
		e.RotSpeed = NumberRange.new(-60, 60)
		e.Size = NumberSequence.new(0.22)
		e.Transparency = NumberSequence.new(0.1)
		e.Color = ColorSequence.new(Color3.fromRGB(250, 252, 255))
	end)
	snow.MaxRate = if touch then conf.SnowRate * 0.6 else conf.SnowRate
	snow.Offset = Vector3.new(0, 36, 0)

	local sand = newAmbience("Desert", Vector3.new(70, 16, 70), function(e)
		e.Lifetime = NumberRange.new(2.5, 3.5)
		e.Speed = NumberRange.new(10, 15)
		e.EmissionDirection = Enum.NormalId.Right
		e.SpreadAngle = Vector2.new(8, 8)
		e.Acceleration = Vector3.new(0, 0.6, 0)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.6), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(Color3.fromRGB(232, 200, 140))
	end)
	sand.MaxRate = if touch then conf.SandRate * 0.6 else conf.SandRate
	sand.Offset = Vector3.new(-30, 6, 0)

	local motes = newAmbience("Cave", Vector3.new(60, 24, 60), function(e)
		e.Lifetime = NumberRange.new(4, 6)
		e.Speed = NumberRange.new(0.5, 1.5)
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, 0.3, 0)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(Color3.fromRGB(120, 210, 255), Color3.fromRGB(190, 130, 255))
	end)
	motes.MaxRate = if touch then conf.MoteRate * 0.6 else conf.MoteRate
	motes.Offset = Vector3.new(0, 4, 0)

	local sparks = newAmbience("Tech", Vector3.new(60, 6, 60), function(e)
		e.Lifetime = NumberRange.new(2.5, 3.5)
		e.Speed = NumberRange.new(3, 5)
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.new(20, 20)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(Color3.fromRGB(255, 90, 200), Color3.fromRGB(70, 230, 255))
	end)
	sparks.MaxRate = if touch then conf.SparkRate * 0.6 else conf.SparkRate
	sparks.Offset = Vector3.new(0, -3, 0)

	ambience = { snow, sand, motes, sparks }
end

-- ---------------------------------------------------------------- Update
local function lightFor(e, range: number, near: boolean)
	if not near then
		if e.Light then
			e.Light.Enabled = false
		end
		return nil
	end
	if not e.Light then
		local light = Instance.new("PointLight")
		light.Range = range
		light.Color = e.Part.Color
		light.Brightness = 1
		light.Parent = e.Part
		e.Light = light
	end
	e.Light.Enabled = true
	return e.Light
end

local function update(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	local camPos = camera.CFrame.Position
	local clock = Lighting.ClockTime
	local night = math.clamp((math.abs(clock - 12) - 5.5) / 1.5, 0, 1)
	local cull = cfg.CullDistance

	for i = #entries, 1, -1 do
		local e = entries[i]
		local part = e.Part
		if not part.Parent then
			table.remove(entries, i)
		else
			local dist = (e.Base.Position - camPos).Magnitude
			if dist < cull then
				local kind = e.Kind
				local ph = e.Phase
				local near = dist < cfg.LightDistance
				if kind == "Sea" then
					part.CFrame = e.Base * CFrame.new(0, math.sin(t * 0.9 + ph) * 0.18, 0)
					part.Transparency = math.clamp(e.BaseT + math.sin(t * 1.4 + ph) * 0.05, 0, 1)
				elseif kind == "Beacon" then
					local pulse = 0.5 + 0.5 * math.sin(t * 2.2)
					part.Transparency = math.clamp(e.BaseT + (1 - pulse) * 0.25, 0, 1)
					local light = lightFor(e, LIGHT_RANGE.Beacon, near)
					if light then
						light.Brightness = (0.8 + 2.6 * pulse * pulse * pulse) * (0.5 + 0.5 * night)
					end
				elseif kind == "Hologram" then
					part.CFrame = e.Base * CFrame.new(0, math.sin(t * 1.2) * 0.9, 0) * CFrame.Angles(0, t * 0.8, 0)
					part.Size = e.BaseSize * (1 + math.sin(t * 2.4) * 0.05)
					part.Transparency = math.clamp(e.BaseT + 0.12 + math.sin(t * 3.1) * 0.08, 0, 1)
					local light = lightFor(e, LIGHT_RANGE.Hologram, near)
					if light then
						light.Brightness = 1.2 + math.sin(t * 3.1) * 0.3
					end
				elseif kind == "Neon" then
					part.Transparency = math.clamp(e.BaseT + (0.5 + 0.5 * math.sin(t * 2.5 + ph)) * 0.3, 0, 1)
				elseif kind == "GreatCrystal" then
					part.CFrame = e.Base * CFrame.new(0, math.sin(t * 0.8) * 0.4, 0)
					part.Transparency = math.clamp(e.BaseT + (0.5 + 0.5 * math.sin(t * 1.6)) * 0.15, 0, 1)
					local light = lightFor(e, LIGHT_RANGE.GreatCrystal, near)
					if light then
						light.Brightness = 1.4 + math.sin(t * 1.6) * 0.5
					end
				elseif kind == "Crystal" then
					part.Transparency = math.clamp(e.BaseT + (0.5 + 0.5 * math.sin(t * 1.6 + ph)) * 0.18, 0, 1)
				elseif kind == "Cap" then
					part.Size = e.BaseSize * (1 + math.sin(t * 1.8 + ph) * 0.04)
					part.Transparency = math.clamp(e.BaseT + (0.5 + 0.5 * math.sin(t * 1.8 + ph)) * 0.15, 0, 1)
					local light = lightFor(e, LIGHT_RANGE.Cap, near)
					if light then
						light.Brightness = 1.0 + math.sin(t * 1.8 + ph) * 0.4
					end
				elseif kind == "Water" then
					part.Transparency = math.clamp(e.BaseT + math.sin(t * 1.2 + ph) * 0.06, 0, 1)
				elseif kind == "Umbrella" then
					part.CFrame = e.Base * CFrame.Angles(math.sin(t * 0.8 + ph) * 0.03, 0, math.sin(t * 1.1 + ph) * 0.04)
				elseif kind == "Cart" then
					part.CFrame = e.Base * CFrame.new(0, 0, math.sin(t * 0.5 + ph) * 0.5) * CFrame.Angles(0, 0, math.sin(t * 1.6 + ph) * 0.02)
				elseif kind == "NodeGlow" then
					part.Transparency = math.clamp(e.BaseT + (0.5 + 0.5 * math.sin(t * 2 + ph)) * 0.12, 0, 1)
					local light = lightFor(e, LIGHT_RANGE.NodeGlow, near)
					if light then
						light.Brightness = 0.7 + math.sin(t * 2 + ph) * 0.25
					end
				end
			elseif e.Light then
				e.Light.Enabled = false
			end
		end
	end

	-- Mausam: sirf wahi zone jisme player hai
	local zone = player:GetAttribute("AreaZone")
	local off = reduced()
	for _, a in ambience do
		local target = if (not off) and zone == a.Zone then 1 else 0
		a.Amount += (target - a.Amount) * (1 - math.exp(-dt * 2))
		a.Emitter.Rate = a.MaxRate * a.Amount
		a.Part.Position = camPos + a.Offset
	end
end

-- Naye area me jaane par camera halka "whoosh" (FOV thoda failta hai)
local function onAreaChanged()
	if reduced() or os.clock() - startClock < 8 then
		return
	end
	local name = player:GetAttribute("Area")
	if type(name) ~= "string" or name == "" or name == "Roads" then
		return
	end
	local now = os.clock()
	if now - lastAreaFx < 4 then
		return
	end
	lastAreaFx = now
	CameraFX.Zoom(cfg.AreaFov)
	Sfx.Play("Whoosh", 0.2)
end

function RegionAnim.Init()
	local world = workspace:WaitForChild("World", 30)
	if not world then
		return
	end
	for _, d in world:GetDescendants() do
		register(d)
	end
	world.DescendantAdded:Connect(register)

	buildAmbience()
	player:GetAttributeChangedSignal("Area"):Connect(onAreaChanged)
	RunService.RenderStepped:Connect(update)
end

return RegionAnim
