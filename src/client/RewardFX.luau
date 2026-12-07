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
	local scale = player:GetAttribute("AnimQuality") or (if UserInputService.TouchEnabled then 0.6 else 1)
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
