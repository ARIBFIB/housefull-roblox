--!nonstrict
-- LightingService: sets up a nicer-looking daytime scene.

local Lighting = game:GetService("Lighting")

local LightingService = {}

local function ensure(className: string, name: string)
	local inst = Lighting:FindFirstChild(name)
	if not inst then
		inst = Instance.new(className)
		inst.Name = name
		inst.Parent = Lighting
	end
	return inst
end

function LightingService.Init()
	Lighting.ClockTime = 15
	Lighting.Brightness = 2.5
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(90, 90, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 125, 140)
	Lighting.ExposureCompensation = 0.2

	local atmosphere = ensure("Atmosphere", "Atmosphere")
	atmosphere.Density = 0.25
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(199, 210, 230)
	atmosphere.Decay = Color3.fromRGB(106, 112, 125)
	atmosphere.Glare = 0
	atmosphere.Haze = 1

	local bloom = ensure("BloomEffect", "Bloom")
	bloom.Intensity = 0.3
	bloom.Size = 24
	bloom.Threshold = 1.5

	local rays = ensure("SunRaysEffect", "SunRays")
	rays.Intensity = 0.08
	rays.Spread = 0.6

	local grade = ensure("ColorCorrectionEffect", "ColorGrade")
	grade.Saturation = 0.12
	grade.Contrast = 0.06
end

return LightingService