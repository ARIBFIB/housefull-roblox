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
