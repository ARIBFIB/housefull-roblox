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
