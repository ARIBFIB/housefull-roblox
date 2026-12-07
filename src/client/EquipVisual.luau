--!nonstrict
-- EquipVisual (change2): equip kiya hua gear character par dikhta hai, aur equip / unequip par chhota animation.
--   Tool = peeth par rarity ke rang ka thaila | Accessory = gale me scarf | Charm = sar ke gird ghoomta chamakta orb
--   Naya gear lagne par: chhota se bada pop + chheente + "Interact" pose + sound. Hatane par: chhota hokar ghaib.
--   Epic aur upar ke gear par halki chamak. Join / respawn par chup-chaap (bina pop) wapas lag jata hai.
-- Sirf is player ki screen par (client-side). Gear ke stats / server data kuch nahi badalta. Band karne ke liye Animations.Equip.Visuals = false.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Animations = require(ReplicatedStorage.Shared.Animations)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local CharacterAnim = require(script.Parent.CharacterAnim)
local Sfx = require(script.Parent.Sfx)

local EquipVisual = {}

local player = Players.LocalPlayer
local folder = nil
local slots = {} -- [slot] = { Uid, Id, Parts = { { Part, Size } }, Orb }
local lastEquipped = {} -- [slot] = { Uid, Id }
local firstData = true
local character = nil

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function colorOf(def)
	local rarity = Equipment.RarityById[def.Rarity]
	return if rarity then rarity.Color else Color3.fromRGB(190, 195, 205)
end

local function isHigh(def): boolean
	return (Equipment.RarityIndex[def.Rarity] or 1) >= 4
end

local function makePart(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function weld(torso: BasePart, part: BasePart, offset: CFrame)
	local w = Instance.new("Weld")
	w.Part0 = torso
	w.Part1 = part
	w.C0 = offset
	w.Parent = part
end

local function sparkle(part: BasePart, color: Color3, count: number, rate: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(2, 5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.8
	emitter.Parent = part
	if count > 0 then
		emitter:Emit(if UserInputService.TouchEnabled then math.ceil(count * 0.6) else count)
	end
	return emitter
end

local function popIn(entry, burstColor: Color3?)
	for _, e in entry.Parts do
		if reduced() then
			e.Part.Size = e.Size
		else
			e.Part.Size = e.Size * 0.05
			TweenService:Create(e.Part, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = e.Size }):Play()
		end
	end
	if burstColor and not reduced() and entry.Parts[1] then
		sparkle(entry.Parts[1].Part, burstColor, 14, 0)
	end
end

local function remove(slot: string, animated: boolean)
	local entry = slots[slot]
	slots[slot] = nil
	if not entry then
		return
	end
	if animated and not reduced() then
		for _, e in entry.Parts do
			TweenService:Create(e.Part, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = e.Size * 0.05 }):Play()
		end
		task.delay(0.25, function()
			for _, e in entry.Parts do
				e.Part:Destroy()
			end
		end)
	else
		for _, e in entry.Parts do
			e.Part:Destroy()
		end
	end
end

local function build(slot: string, uid: string, def, silent: boolean)
	local char = character
	if not char or not char.Parent then
		return
	end
	local torso = char:FindFirstChild("UpperTorso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local color = colorOf(def)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)
	local entry = { Uid = uid, Id = def.Id, Parts = {} }

	if slot == "Tool" then
		local body = makePart("EqToolBody", Vector3.new(1.3, 1.5, 0.5), dark, torso)
		weld(torso, body, CFrame.new(0, 0.05, 0.75))
		local flap = makePart("EqToolFlap", Vector3.new(1.35, 0.5, 0.58), color, torso)
		weld(torso, flap, CFrame.new(0, 0.6, 0.75))
		table.insert(entry.Parts, { Part = body, Size = body.Size })
		table.insert(entry.Parts, { Part = flap, Size = flap.Size })
	elseif slot == "Accessory" then
		local ring = makePart("EqScarfRing", Vector3.new(2.3, 0.45, 1.35), color, torso)
		weld(torso, ring, CFrame.new(0, 0.72, 0))
		local tail = makePart("EqScarfTail", Vector3.new(0.5, 1.2, 0.25), dark, torso)
		weld(torso, tail, CFrame.new(0.55, 0.1, -0.62))
		table.insert(entry.Parts, { Part = ring, Size = ring.Size })
		table.insert(entry.Parts, { Part = tail, Size = tail.Size })
	elseif slot == "Charm" then
		local orb = makePart("EqCharmOrb", Vector3.new(0.8, 0.8, 0.8), color, folder)
		orb.Shape = Enum.PartType.Ball
		orb.Material = Enum.Material.Neon
		orb.Anchored = true
		orb.Massless = false
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 9
		light.Brightness = 0.8
		light.Parent = orb
		table.insert(entry.Parts, { Part = orb, Size = orb.Size })
		entry.Orb = orb
	end

	if #entry.Parts == 0 then
		return
	end
	if isHigh(def) then
		sparkle(entry.Parts[1].Part, color, 0, 3)
	end
	slots[slot] = entry
	if not silent then
		popIn(entry, color)
	else
		for _, e in entry.Parts do
			e.Part.Size = e.Size
		end
	end
end

local function sync(equipped, items, silent: boolean)
	local changed = false
	for _, slot in Equipment.Slots do
		local uid = equipped and equipped[slot]
		local def = nil
		if uid and items then
			for _, item in items do
				if item.Uid == uid then
					def = Equipment.ById[item.Id]
					break
				end
			end
		end
		local current = slots[slot]
		if not def then
			if current then
				remove(slot, not silent)
				changed = true
			end
			lastEquipped[slot] = nil
		elseif not current or current.Uid ~= uid or current.Id ~= def.Id then
			remove(slot, not silent)
			build(slot, uid, def, silent)
			changed = true
			lastEquipped[slot] = { Uid = uid, Id = def.Id }
		end
	end
	if changed and not silent and not reduced() then
		CharacterAnim.Play("Interact")
		Sfx.Play("Pop", 0.1)
	end
end

local function rebuildFromCache()
	for _, slot in Equipment.Slots do
		remove(slot, false)
		local last = lastEquipped[slot]
		local def = last and Equipment.ById[last.Id]
		if def then
			build(slot, last.Uid, def, true)
		end
	end
end

local function bind(char: Model)
	character = nil
	for _, slot in Equipment.Slots do
		remove(slot, false)
	end
	local torso = char:WaitForChild("UpperTorso", 10)
	if not torso then
		return
	end
	character = char
	rebuildFromCache()
end

local function update()
	local entry = slots.Charm
	if not entry or not entry.Orb or not entry.Orb.Parent then
		return
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local t = os.clock()
	local angle = t * 1.2
	local bob = math.sin(t * 2) * 0.25
	local offset = Vector3.new(math.cos(angle) * 2.4, 2.8 + bob, math.sin(angle) * 2.4)
	entry.Orb.CFrame = CFrame.new(root.Position + offset)
end

function EquipVisual.Init()
	if Animations.Equip and Animations.Equip.Visuals == false then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "LocalEquip"
	folder.Parent = workspace

	player.CharacterAdded:Connect(function(char)
		task.spawn(bind, char)
	end)
	if player.Character then
		task.spawn(bind, player.Character)
	end
	RunService.RenderStepped:Connect(update)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local dataRemote = remotes:WaitForChild("EquipData", 15)
	if not dataRemote then
		return
	end
	dataRemote.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then
			return
		end
		local silent = firstData
		firstData = false
		if not character then
			-- Character abhi tayyar nahi: sirf yaad rakho, bind() chup-chaap laga dega
			for _, slot in Equipment.Slots do
				local uid = data.Equipped and data.Equipped[slot]
				local def = nil
				for _, item in data.Items or {} do
					if item.Uid == uid then
						def = Equipment.ById[item.Id]
					end
				end
				lastEquipped[slot] = if def then { Uid = uid, Id = def.Id } else nil
			end
			return
		end
		sync(data.Equipped, data.Items, silent)
	end)

	-- Pehla data pehle hi aa chuka ho sakta hai: dobara maango (EquipmentUI bhi yehi karta hai)
	task.delay(1.5, function()
		local request = remotes:FindFirstChild("EquipRequest")
		if request and firstData then
			request:FireServer()
		end
	end)
end

return EquipVisual
