--!nonstrict
-- WorldExpansion (change11): naye zones (Pet Meadow, Forge Hill), unke roads aur "area" tracking.
-- WorldService apne helpers ("kit") yahan bhejta hai: { make, box, vcyl, billboard, addPrompt, openPanelFor, tree, stall, GY }.
-- Naya zone jodna: WorldExpansion.Builders[zoneId] = function(model, zone, kit) ... end

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)

local WorldExpansion = {}
WorldExpansion.Builders = {}

local STONE = Color3.fromRGB(190, 180, 160)
local WOOD = Color3.fromRGB(150, 110, 75)

-- ---------------------------------------------------------------
-- Chhote helpers
-- ---------------------------------------------------------------
-- Gol baar (fence). gapIndex wali jagah rail nahi lagti = darwaza.
local function fenceRing(kit, parent: Instance, cx: number, cz: number, radius: number, posts: number, gapIndex: number)
	local points = {}
	for i = 0, posts - 1 do
		local a = i / posts * math.pi * 2
		points[i] = Vector3.new(cx + math.cos(a) * radius, 0, cz + math.sin(a) * radius)
		kit.box(parent, "FencePost", 0.8, 3.5, 0.8, points[i].X, points[i].Z, WOOD, Enum.Material.Wood)
	end
	for i = 0, posts - 1 do
		if i ~= gapIndex then
			local p1 = points[i]
			local p2 = points[(i + 1) % posts]
			for _, h in { 1.2, 2.6 } do
				local a = Vector3.new(p1.X, kit.GY + h, p1.Z)
				local b = Vector3.new(p2.X, kit.GY + h, p2.Z)
				kit.make(parent, "FenceRail", Vector3.new(0.35, 0.35, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), WOOD, Enum.Material.Wood)
			end
		end
	end
end

local function rock(kit, parent: Instance, x: number, z: number, size: number, yaw: number)
	local color = Color3.fromRGB(105, 108, 118)
	kit.make(parent, "Rock", Vector3.new(size, size * 0.8, size * 0.9), CFrame.new(x, kit.GY + size * 0.4, z) * CFrame.Angles(0, yaw, 0), color, Enum.Material.Slate)
	kit.make(parent, "RockTop", Vector3.new(size * 0.6, size * 0.5, size * 0.55), CFrame.new(x + size * 0.1, kit.GY + size * 0.8 + size * 0.2, z) * CFrame.Angles(0, yaw + 0.6, 0), Color3.fromRGB(120, 124, 134), Enum.Material.Slate)
end

local function lantern(kit, parent: Instance, x: number, z: number)
	kit.box(parent, "LanternPole", 0.5, 6, 0.5, x, z, Color3.fromRGB(60, 60, 68), Enum.Material.Metal)
	local bulb = kit.make(parent, "LanternBulb", Vector3.new(1.4, 1.4, 1.4), Vector3.new(x, kit.GY + 6.6, z), Color3.fromRGB(255, 200, 110), Enum.Material.Neon, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Range = 14
	light.Brightness = 0.8
	light.Parent = bulb
end

-- ---------------------------------------------------------------
-- Pet Meadow: khuli hari jagah, gol fence, pet shop (Pets) + Fusion Pen (Fusion)
-- ---------------------------------------------------------------
WorldExpansion.Builders.Meadow = function(model: Instance, zone, kit)
	local GY = kit.GY
	local cx, cz = zone.X, zone.Z

	-- Pathar ke qadam: arch se shop tak
	for i = 0, 8 do
		local sway = if i % 2 == 0 then -0.8 else 0.8
		kit.box(model, "StepStone", 3.2, 0.2, 3.2, cx + sway, cz - 38 + i * 7, STONE, Enum.Material.Slate)
	end

	-- Pet Shop (peeche, arch ki taraf muun)
	local shopZ = cz + 37
	local frontZ = shopZ - 7
	local shop = kit.box(model, "PetShop", 26, 11, 14, cx, shopZ, Color3.fromRGB(255, 205, 220), Enum.Material.SmoothPlastic)
	kit.make(model, "ShopRoof", Vector3.new(28, 1, 16), Vector3.new(cx, GY + 11.5, shopZ), Color3.fromRGB(230, 110, 150), Enum.Material.SmoothPlastic)
	kit.make(model, "ShopDoor", Vector3.new(5, 8, 0.4), Vector3.new(cx, GY + 4, frontZ - 0.2), Color3.fromRGB(150, 90, 110), Enum.Material.Wood)
	for i = 0, 4 do
		local stripe = if i % 2 == 0 then Color3.fromRGB(255, 120, 160) else Color3.fromRGB(255, 255, 255)
		kit.make(model, "Awning", Vector3.new(5.6, 0.4, 3.5), Vector3.new(cx - 11.2 + i * 5.6, GY + 8.8, frontZ - 1.7), stripe, Enum.Material.SmoothPlastic)
	end
	kit.billboard(shop, "Pet Shop", 10.5, 180, Color3.fromRGB(255, 220, 120))
	kit.addPrompt(shop, "Open Pets", "Pet Shop", kit.openPanelFor("Pets", "Pets"))

	-- Pet displays: pedestal par rang-birangi pets
	local petColors = { Color3.fromRGB(255, 170, 190), Color3.fromRGB(255, 225, 120), Color3.fromRGB(150, 200, 255), Color3.fromRGB(160, 230, 160) }
	for i, x in { cx - 14, cx - 9, cx + 9, cx + 14 } do
		kit.vcyl(model, "Pedestal", 3, 1.2, x, GY + 0.6, frontZ - 4, STONE, Enum.Material.Marble)
		kit.make(model, "PetDisplay", Vector3.new(2.2, 2.2, 2.2), Vector3.new(x, GY + 2.5, frontZ - 4), petColors[i], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end

	-- Fusion Pen: gol fence, beech me chamakta pad
	local px, pz = cx - 30, cz - 20
	fenceRing(kit, model, px, pz, 11, 14, 0)
	local pad = kit.vcyl(model, "FusionPad", 9, 0.6, px, GY + 0.3, pz, Color3.fromRGB(190, 150, 255), Enum.Material.Neon)
	local orb = kit.make(model, "FusionOrb", Vector3.new(2.4, 2.4, 2.4), Vector3.new(px, GY + 3.6, pz), Color3.fromRGB(230, 200, 255), Enum.Material.Neon, Enum.PartType.Ball)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(200, 160, 255)
	glow.Range = 16
	glow.Parent = orb
	kit.billboard(pad, "Fusion Pen", 6, 180, Color3.fromRGB(230, 200, 255))
	kit.addPrompt(pad, "Open Fusion", "Fusion Pen", kit.openPanelFor("Fusion", "Fusion"))

	-- Chhota talaab + phool
	local wx, wz = cx + 30, cz - 15
	local pond = kit.vcyl(model, "PetPond", 16, 0.4, wx, GY + 0.1, wz, Color3.fromRGB(90, 170, 235), Enum.Material.SmoothPlastic)
	pond.Transparency = 0.25
	local flowerColors = { Color3.fromRGB(255, 110, 140), Color3.fromRGB(255, 220, 90), Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 255, 255) }
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		kit.box(model, "Flower", 1.6, 0.9, 1.6, wx + math.cos(a) * 10.5, wz + math.sin(a) * 10.5, flowerColors[(i % 4) + 1], Enum.Material.Grass)
	end

	-- Bhoose ke gathe + ped
	kit.box(model, "HayBale", 3.5, 2.5, 2.5, cx + 37, cz + 8, Color3.fromRGB(225, 195, 100), Enum.Material.Fabric)
	kit.box(model, "HayBale", 3.5, 2.5, 2.5, cx + 41, cz + 8, Color3.fromRGB(225, 195, 100), Enum.Material.Fabric)
	kit.box(model, "HayBale", 3.5, 2.5, 2.5, cx + 39, cz + 8, Color3.fromRGB(215, 185, 90), Enum.Material.Fabric).Position += Vector3.new(0, 2.5, 0)
	for _, p in { { cx - 45, cz + 22 }, { cx - 45, cz + 6 }, { cx + 45, cz + 25 }, { cx + 47, cz - 12 } } do
		kit.tree(model, p[1], p[2])
	end
end

-- ---------------------------------------------------------------
-- Forge Hill: pathreela unchai, seedhiyan, Gear Store (Equipment) + Skill Academy (Skills) + Great Anvil
-- ---------------------------------------------------------------
WorldExpansion.Builders.Forge = function(model: Instance, zone, kit)
	local GY = kit.GY
	local cx, cz = zone.X, zone.Z
	local slate = Color3.fromRGB(95, 100, 112)

	-- Pathar ka raasta + lantern
	kit.make(model, "ForgePath", Vector3.new(8, 0.2, 64), Vector3.new(cx, GY + 0.1, cz - 18), Color3.fromRGB(150, 145, 140), Enum.Material.Cobblestone)
	for _, z in { cz - 35, cz - 20, cz - 5, cz + 10 } do
		lantern(kit, model, cx - 6, z)
		lantern(kit, model, cx + 6, z)
	end

	-- Gear Store (left): pathar ka hall, deewar par dhaalen, bahar talwar rack
	local gx, gz = cx - 27, cz - 22
	local store = kit.box(model, "GearStore", 24, 11, 14, gx, gz, Color3.fromRGB(140, 120, 105), Enum.Material.Brick)
	kit.make(model, "StoreRoof", Vector3.new(26, 1, 16), Vector3.new(gx, GY + 11.5, gz), Color3.fromRGB(70, 60, 60), Enum.Material.Slate)
	kit.make(model, "StoreDoor", Vector3.new(5, 8, 0.4), Vector3.new(gx, GY + 4, gz - 7.2), Color3.fromRGB(70, 55, 45), Enum.Material.Wood)
	for _, sx in { gx - 7, gx + 7 } do
		kit.make(model, "Shield", Vector3.new(0.5, 3.4, 3.4), CFrame.new(sx, GY + 7, gz - 7.3) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(190, 70, 70), Enum.Material.Metal, Enum.PartType.Cylinder)
		kit.make(model, "ShieldBoss", Vector3.new(0.7, 1.2, 1.2), CFrame.new(sx, GY + 7, gz - 7.5) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 210, 90), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	for _, rx in { gx - 9, gx + 9 } do
		kit.box(model, "RackPost", 0.4, 5, 0.4, rx - 1.7, gz - 11, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
		kit.box(model, "RackPost", 0.4, 5, 0.4, rx + 1.7, gz - 11, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
		kit.make(model, "RackBar", Vector3.new(3.8, 0.4, 0.4), Vector3.new(rx, GY + 4.6, gz - 11), Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
		for j = -1, 1 do
			kit.make(model, "SwordBlade", Vector3.new(0.35, 3.4, 0.12), Vector3.new(rx + j * 0.9, GY + 2.7, gz - 11), Color3.fromRGB(215, 220, 230), Enum.Material.Metal)
			kit.make(model, "SwordHilt", Vector3.new(1, 0.3, 0.2), Vector3.new(rx + j * 0.9, GY + 4.5, gz - 11), Color3.fromRGB(255, 200, 80), Enum.Material.Metal)
		end
	end
	kit.billboard(store, "Gear Store", 9.5, 180, Color3.fromRGB(255, 220, 120))
	kit.addPrompt(store, "Open Gear", "Gear Store", kit.openPanelFor("Equipment", "Equipment"))

	-- Terrace + seedhiyan (3 qadam, har ek 1 stud uncha)
	local tz = cz + 36
	kit.box(model, "Terrace", 56, 3, 22, cx, tz, slate, Enum.Material.Slate)
	for i = 1, 3 do
		kit.box(model, "Step", 14, i, 3, cx, cz + 14.5 + i * 3, Color3.fromRGB(135, 138, 148), Enum.Material.Slate)
	end

	-- Skill Academy: terrace ke upar
	local ay = GY + 3
	local academy = kit.make(model, "SkillAcademy", Vector3.new(16, 14, 12), Vector3.new(cx, ay + 7, tz + 3), Color3.fromRGB(110, 120, 190), Enum.Material.SmoothPlastic)
	kit.make(model, "AcademyRoof", Vector3.new(18, 1, 14), Vector3.new(cx, ay + 14.5, tz + 3), Color3.fromRGB(60, 65, 120), Enum.Material.Slate)
	kit.make(model, "AcademyDoor", Vector3.new(5, 8, 0.4), Vector3.new(cx, ay + 4, tz - 3.2), Color3.fromRGB(70, 55, 45), Enum.Material.Wood)
	kit.make(model, "AcademyDome", Vector3.new(6, 6, 6), Vector3.new(cx, ay + 17, tz + 3), Color3.fromRGB(190, 210, 255), Enum.Material.Neon, Enum.PartType.Ball)
	kit.billboard(academy, "Skill Academy", 11.5, 200, Color3.fromRGB(255, 220, 120))
	kit.addPrompt(academy, "Open Skills", "Skill Academy", kit.openPanelFor("Skills", "Skills"))

	-- Great Anvil (landmark)
	local ax, az = cx + 27, cz - 18
	local dark = Color3.fromRGB(55, 58, 66)
	kit.make(model, "AnvilBase", Vector3.new(6, 4, 5), Vector3.new(ax, GY + 2, az), dark, Enum.Material.Metal)
	kit.make(model, "AnvilWaist", Vector3.new(3, 2, 3.2), Vector3.new(ax, GY + 5, az), dark, Enum.Material.Metal)
	local top = kit.make(model, "AnvilTop", Vector3.new(11, 2.4, 5), Vector3.new(ax, GY + 7.2, az), Color3.fromRGB(75, 78, 88), Enum.Material.Metal)
	kit.make(model, "AnvilHeat", Vector3.new(7, 0.3, 1.2), Vector3.new(ax, GY + 8.55, az), Color3.fromRGB(255, 120, 40), Enum.Material.Neon)
	kit.billboard(top, "Great Anvil", 5, 180)

	-- Bhatti (furnace) + chimney
	local fx, fz = cx + 39, cz + 8
	local furnace = kit.box(model, "Furnace", 9, 10, 8, fx, fz, Color3.fromRGB(70, 60, 58), Enum.Material.Brick)
	local fire = kit.make(model, "FurnaceGlow", Vector3.new(0.4, 4, 5), Vector3.new(fx - 4.6, GY + 3.5, fz), Color3.fromRGB(255, 130, 40), Enum.Material.Neon)
	local fireLight = Instance.new("PointLight")
	fireLight.Color = Color3.fromRGB(255, 140, 60)
	fireLight.Range = 18
	fireLight.Parent = fire
	kit.make(model, "Chimney", Vector3.new(2.5, 6, 2.5), Vector3.new(fx, GY + 13, fz), Color3.fromRGB(60, 55, 55), Enum.Material.Brick)
	kit.billboard(furnace, "The Forge", 8, 160)

	-- Chattane (pahaadi ehsaas)
	rock(kit, model, cx - 45, cz + 5, 8, 0.4)
	rock(kit, model, cx + 47, cz - 12, 9, 1.1)
	rock(kit, model, cx + 43, cz + 45, 7, 2.0)
	rock(kit, model, cx - 46, cz - 18, 6, 0.9)
end

-- ---------------------------------------------------------------
-- Roads: neeche ki dusri qatar ke liye zameen + sadak
-- kit = { make, box, strip, GY }. strip(name, size, x, z) WorldService ka road helper hai.
-- ---------------------------------------------------------------
function WorldExpansion.BuildRoads(world: Instance, kit)
	-- Baseplate (z 256 tak) ke aage ki zameen. Zone ground se 0.1 neeche, taake z-fight na ho.
	kit.make(world, "SouthLand", Vector3.new(400, 1, 160), Vector3.new(0, kit.GY - 0.6, 320), Color3.fromRGB(105, 160, 85), Enum.Material.Grass)
	kit.strip("SouthRoad", Vector3.new(12, 0.3, 24), 0, 251)
	kit.strip("SouthCross", Vector3.new(150, 0.3, 10), 0, 262)
	for _, zone in World.Zones do
		if (zone.Row or 1) == 2 then
			kit.strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 16), zone.X, 274)
		end
	end
end

-- ---------------------------------------------------------------
-- Area tracking: player kis jagah hai (client banner dikhata hai)
-- Attributes: Area = naam, AreaZone = zone Id ("" agar zone me nahi)
-- ---------------------------------------------------------------
function WorldExpansion.UpdateArea(player: Player, pos: Vector3)
	local half = World.ZoneSize / 2
	local areaName = if pos.Z < 125 then "Town Center" else "Roads"
	local areaZone = ""
	for _, zone in World.Zones do
		if math.abs(pos.X - zone.X) <= half and math.abs(pos.Z - zone.Z) <= half then
			areaName = zone.Name
			areaZone = zone.Id
			break
		end
	end
	if player:GetAttribute("Area") ~= areaName then
		player:SetAttribute("AreaZone", areaZone)
		player:SetAttribute("Area", areaName)
	end
end

return WorldExpansion
