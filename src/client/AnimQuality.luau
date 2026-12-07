--!nonstrict
-- AnimQuality (change56): device ke hisaab se animation effects ka "quality" (0.4 .. 1).
--   Phone (touch, keyboard nahi) = Animations.Quality.Phone. FPS gir jaye to khud kam, theek ho to wapas badhta hai.
--   Player attribute "AnimQuality" me likhta hai; baqi modules use padhte hain: player:GetAttribute("AnimQuality") or 1
--   AnimQuality.Count(n) = particle / puff ginti ko quality se scale karta hai (kam se kam 1).
-- "ReduceMotion" (Settings) ka apna kaam alag hai, ye usse nahi chhedta.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)

local AnimQuality = {}

local player = Players.LocalPlayer
local cfg = Animations.Quality
local level = 1

local function deviceCap(): number
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return cfg.Phone
	end
	return 1
end

local function apply(value: number)
	level = value
	player:SetAttribute("AnimQuality", value)
end

function AnimQuality.Get(): number
	return level
end

function AnimQuality.Count(n: number): number
	return math.max(1, math.floor(n * level + 0.5))
end

function AnimQuality.Reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

function AnimQuality.Init()
	apply(deviceCap())
	local started = os.clock()
	local frames = 0
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		frames += 1
		elapsed += dt
		if elapsed < cfg.Check then
			return
		end
		local fps = frames / elapsed
		frames = 0
		elapsed = 0
		-- join ke pehle 8 second (loading hitch) ko ginti me nahi lete
		if os.clock() - started < 8 then
			return
		end
		local cap = deviceCap()
		local target = cap
		if fps < cfg.LowFps then
			target = math.min(cap, 0.4)
		elseif fps < cfg.MidFps then
			target = math.min(cap, 0.7)
		end
		if target < level then
			apply(target) -- gir-na turant
		elseif target > level and fps >= cfg.MidFps + 8 then
			apply(target) -- badhna sirf jab FPS achi ho
		end
	end)
end

return AnimQuality
