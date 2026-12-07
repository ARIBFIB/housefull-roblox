--!nonstrict
-- AssetLoader (change58): Assets.Models ke Creator Store models ko safe tareeke se world me lagata hai.
-- Safe = har Script / LocalScript / ModuleScript / Remote / Bindable / Sound hata diya jaata hai; bahut zyada Script wala model reject;
-- bahut bade (MaxParts se zyada) model reject. Sab parts Anchored. Zone ke center se offset, zameen par baithta hai.
-- InsertService.LoadAsset ke liye model public (free) ya aapka apna hona chahiye. Fail ho to sirf warn, game chalta rahe.
-- Init WorldService.Init ke BAAD chalao (World ki zameen tab tak ban chuki hoti hai).

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Assets = require(ReplicatedStorage.Shared.Assets)
local World = require(ReplicatedStorage.Shared.World)

local AssetLoader = {}

local templates = {} -- [assetId] = Model | false

local function isBanned(inst: Instance): boolean
	return inst:IsA("LuaSourceContainer")
		or inst:IsA("RemoteEvent")
		or inst:IsA("RemoteFunction")
		or inst:IsA("BindableEvent")
		or inst:IsA("BindableFunction")
		or inst:IsA("Sound")
end

-- true = model theek hai (kharab cheezein hata di gayin), false = reject
local function sanitize(model: Instance, label: string): boolean
	local scripts = 0
	local parts = 0
	local doomed = {}
	for _, inst in model:GetDescendants() do
		if inst:IsA("LuaSourceContainer") then
			scripts += 1
		end
		if inst:IsA("BasePart") then
			parts += 1
		end
		if isBanned(inst) then
			table.insert(doomed, inst)
		end
	end
	if scripts >= Assets.Safety.RejectIfScripts then
		warn(`[Assets] {label}: {scripts} script mile, model suspicious, reject kiya.`)
		return false
	end
	if parts > Assets.Safety.MaxParts then
		warn(`[Assets] {label}: {parts} parts (limit {Assets.Safety.MaxParts}), bahut bhari, reject kiya.`)
		return false
	end
	for _, inst in doomed do
		inst:Destroy()
	end
	if #doomed > 0 then
		print(`[Assets] {label}: {#doomed} script/remote/sound hata diye.`)
	end
	return true
end

local function loadTemplate(entry)
	local id = tonumber(Assets.Url(entry.Id):match("%d+"))
	if not id then
		return nil
	end
	if templates[id] ~= nil then
		return templates[id] or nil
	end
	local label = entry.Name or tostring(id)
	local ok, container = pcall(InsertService.LoadAsset, InsertService, id)
	if not ok or not container then
		warn(`[Assets] {label} ({id}) load nahi hua: {container}`)
		templates[id] = false
		return nil
	end
	local model = container
	local children = container:GetChildren()
	if #children == 1 then
		model = children[1]
	end
	if not model:IsA("Model") then
		local wrap = Instance.new("Model")
		for _, child in children do
			child.Parent = wrap
		end
		model = wrap
	end
	if not sanitize(model, label) then
		templates[id] = false
		container:Destroy()
		return nil
	end
	model.Parent = nil
	container:Destroy()
	templates[id] = model
	return model
end

local function zoneCenter(zoneId: string?): (number, number)
	local zone = zoneId and World.ZoneById[zoneId]
	if zone then
		return zone.X, zone.Z
	end
	return 0, 0
end

local function place(folder: Folder, entry)
	local template = loadTemplate(entry)
	if not template then
		return
	end
	local model = template:Clone()
	model.Name = entry.Name or "AssetModel"
	local collide = entry.Collide
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
			if collide ~= nil then
				inst.CanCollide = collide
			end
			if inst.Size.Magnitude < 1.5 then
				inst.CastShadow = false
			end
		end
	end
	if entry.Scale and entry.Scale ~= 1 then
		pcall(function()
			model:ScaleTo(entry.Scale)
		end)
	end
	local cx, cz = zoneCenter(entry.Zone)
	local x, z = cx + (entry.X or 0), cz + (entry.Z or 0)
	model:PivotTo(CFrame.new(x, World.GroundY, z) * CFrame.Angles(0, math.rad(entry.Rot or 0), 0))
	-- zameen par baithao: model ka sabse neecha hissa = ground
	local boxCf, boxSize = model:GetBoundingBox()
	local bottom = boxCf.Position.Y - boxSize.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, World.GroundY + (entry.Y or 0) - bottom, 0))
	model.Parent = folder
end

function AssetLoader.Init()
	local list = Assets.Models
	if type(list) ~= "table" or #list == 0 then
		return
	end
	local folder = Workspace:FindFirstChild("WorldAssets")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "WorldAssets"
		folder.Parent = Workspace
	end
	for _, entry in list do
		if Assets.Url(entry.Id) ~= "" then
			task.spawn(function()
				local ok, err = pcall(place, folder, entry)
				if not ok then
					warn(`[Assets] {entry.Name or entry.Id} lagane me galti: {err}`)
				end
			end)
		end
	end
end

return AssetLoader
