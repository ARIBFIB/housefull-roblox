--!nonstrict
-- Builds a furniture Model from the catalog. Used by the server (real items) and the client (ghost).
-- The model's PrimaryPart ("Root") sits 0.1 above the floor, at the footprint center.

local Furniture = require(script.Parent.Furniture)

local FurnitureBuilder = {}

function FurnitureBuilder.Build(id: string, isGhost: boolean?)
	local def = Furniture.Items[id]
	local model = Instance.new("Model")
	model.Name = id

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.Transparency = 1
	root.Size = Vector3.new(def.Footprint.X, 0.2, def.Footprint.Y)
	root.CFrame = CFrame.new(0, 0.1, 0)
	root.Parent = model
	model.PrimaryPart = root

	for _, p in def.Parts do
		local part = Instance.new("Part")
		part.Anchored = true
		part.Size = p.Size
		part.CFrame = CFrame.new(p.Offset)
		part.Color = p.Color
		part.Material = p.Material or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if p.Ball then
			part.Shape = Enum.PartType.Ball
		end
		if isGhost then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Transparency = 0.35
		end
		part.Parent = model
		if p.Light and not isGhost then
			local light = Instance.new("PointLight")
			light.Range = 14
			light.Brightness = 1.2
			light.Color = Color3.fromRGB(255, 220, 150)
			light.Parent = part
		end
	end
	return model
end

return FurnitureBuilder