--!nonstrict
-- BuildingFX (change3): imaratein zinda. Sab sirf is player ki screen par.
--   E dabane par (Shop, Bank, Gear Lodge ... koi bhi Panel wali imarat): darwaza khulta hai, chhat uchhalti hai, chheente, "Open" sound
--   Raat ko darwaze se garam roshni, aur paas jaane par roshni thodi tez ("swagat")
-- Door / Roof parts WorldService.buildProps se aate hain (Zone_* model me). Settings: Animations.Building.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local Sfx = require(script.Parent.Sfx)

local BuildingFX = {}

local player = Players.LocalPlayer
local cfg = Animations.Building

local doors = {} -- { Part, Base, Light, Open }
local roofs = {} -- { Part, Base }

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function register(inst: Instance)
	if not inst:IsA("BasePart") or not inst.Anchored then
		return
	end
	if inst.Name == "Door" then
		table.insert(doors, { Part = inst, Base = inst.CFrame, Open = false })
	elseif inst.Name == "Roof" then
		table.insert(roofs, { Part = inst, Base = inst.CFrame })
	end
end

local function nearest(list, position: Vector3, maxDist: number)
	local best, bestDist = nil, maxDist
	for _, e in list do
		if e.Part.Parent then
			local d = (e.Base.Position - position).Magnitude
			if d < bestDist then
				best, bestDist = e, d
			end
		end
	end
	return best
end

local function dustAt(part: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, -part.Size.Y / 2, -1)
	attachment.Parent = part
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.2) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(235, 228, 215))
	emitter.Parent = attachment
	emitter:Emit(if UserInputService.TouchEnabled then 5 else 9)
	Debris:AddItem(attachment, 1.2)
end

local function openDoor(door)
	if door.Open then
		return
	end
	door.Open = true
	-- Kijaaz (hinge) darwaze ke left kone par: aadha width bahar
	local half = door.Part.Size.X / 2
	local open = door.Base * CFrame.new(-half, 0, 0) * CFrame.Angles(0, -cfg.DoorAngle, 0) * CFrame.new(half, 0, 0)
	TweenService:Create(door.Part, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = open }):Play()
	task.delay(cfg.DoorHold, function()
		if door.Part.Parent then
			local close = TweenService:Create(door.Part, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = door.Base })
			close.Completed:Connect(function()
				door.Open = false
			end)
			close:Play()
		else
			door.Open = false
		end
	end)
end

local function bounceRoof(roof)
	if roof.Busy then
		return
	end
	roof.Busy = true
	local up = TweenService:Create(roof.Part, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = roof.Base * CFrame.new(0, cfg.RoofLift, 0) })
	up.Completed:Connect(function()
		local down = TweenService:Create(roof.Part, TweenInfo.new(0.3, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = roof.Base })
		down.Completed:Connect(function()
			roof.Busy = false
		end)
		down:Play()
	end)
	up:Play()
end

local function onTriggered(prompt: ProximityPrompt)
	if reduced() then
		return
	end
	local body = prompt.Parent
	if not body or not body:IsA("BasePart") then
		return
	end
	-- Sirf imarat ka prompt: paas me Door aur Roof ho
	local door = nearest(doors, body.Position, body.Size.Z / 2 + 6)
	local roof = nearest(roofs, body.Position, body.Size.Y / 2 + 8)
	if not door or not roof then
		return
	end
	openDoor(door)
	bounceRoof(roof)
	dustAt(door.Part)
	Sfx.Play("Open", 0.1)
end

local function update()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	local camPos = camera.CFrame.Position
	local clock = Lighting.ClockTime
	local night = math.clamp((math.abs(clock - 12) - 5.5) / 1.5, 0, 1)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local rootPos = root and root.Position
	for i = #doors, 1, -1 do
		local d = doors[i]
		if not d.Part.Parent then
			table.remove(doors, i)
		else
			local near = (d.Base.Position - camPos).Magnitude < cfg.LightDistance
			if night > 0.15 and near then
				if not d.Light then
					local light = Instance.new("PointLight")
					light.Color = Color3.fromRGB(255, 200, 120)
					light.Range = 14
					light.Brightness = 0
					light.Parent = d.Part
					d.Light = light
				end
				local welcome = if rootPos and (rootPos - d.Base.Position).Magnitude < 16 then 0.8 else 0
				d.Light.Enabled = true
				d.Light.Brightness = night * (0.8 + welcome + math.sin(t * 2 + d.Base.X) * 0.08)
			elseif d.Light then
				d.Light.Enabled = false
			end
		end
	end
end

function BuildingFX.Init()
	if not cfg or cfg.Enabled == false then
		return
	end
	local world = workspace:WaitForChild("World", 30)
	if not world then
		return
	end
	for _, d in world:GetDescendants() do
		register(d)
	end
	world.DescendantAdded:Connect(register)
	ProximityPromptService.PromptTriggered:Connect(onTriggered)
	RunService.RenderStepped:Connect(update)
end

return BuildingFX
