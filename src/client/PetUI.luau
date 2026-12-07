--!nonstrict
-- PetUI: "Pets" button, egg shop (with odds), collection grid, hatch popup,
-- and local pet models that follow every player (visual only, no server cost).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Pets = require(ReplicatedStorage.Shared.Pets)

local PetUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local CARD = Color3.fromRGB(32, 34, 44)
local TAB_ON = Color3.fromRGB(255, 150, 90)
local TAB_OFF = Color3.fromRGB(60, 62, 76)

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, color: Color3, size: number?)
	local b = Instance.new("TextButton")
	b.Text = text
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = size or 14
	b.TextColor3 = Color3.fromRGB(20, 20, 20)
	b.Parent = parent
	corner(b, 8)
	return b
end

-- ---------------------------------------------------------------
-- Pets that follow players (all drawn locally)
-- ---------------------------------------------------------------
local function buildPetModel(def)
	local rarity = Pets.Rarities[def.Rarity]
	local s = rarity.Size

	local model = Instance.new("Model")
	model.Name = "Pet_" .. def.Name

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(s, s, s)
	body.Color = def.Color
	body.Material = if def.Rarity == "Legendary" then Enum.Material.Neon else Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.Parent = model
	model.PrimaryPart = body

	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(s * 0.2, s * 0.2, s * 0.2)
		eye.Color = Color3.fromRGB(20, 20, 25)
		eye.Material = Enum.Material.SmoothPlastic
		eye.Anchored = true
		eye.CanCollide = false
		eye.CanQuery = false
		eye.CanTouch = false
		eye.CFrame = body.CFrame * CFrame.new(side * s * 0.22, s * 0.12, -s * 0.44)
		eye.Parent = model
	end

	-- little ears so the pets read as animals
	for _, side in { -1, 1 } do
		local ear = Instance.new("Part")
		ear.Size = Vector3.new(s * 0.25, s * 0.35, s * 0.2)
		ear.Color = def.Color
		ear.Material = body.Material
		ear.Anchored = true
		ear.CanCollide = false
		ear.CanQuery = false
		ear.CanTouch = false
		ear.CFrame = body.CFrame * CFrame.new(side * s * 0.3, s * 0.52, 0)
		ear.Parent = model
	end

	if def.Rarity == "Rare" or def.Rarity == "Legendary" then
		local glow = Instance.new("PointLight")
		glow.Color = rarity.Color
		glow.Range = 8
		glow.Brightness = 1.5
		glow.Parent = body
	end
	return model
end

local function startFollowing()
	local folder = Instance.new("Folder")
	folder.Name = "LocalPets"
	folder.Parent = workspace

	local active = {} -- [Player] = { Id, Model, Placed }

	local function refresh(p: Player)
		local id = p:GetAttribute("PetId")
		local current = active[p]
		if current and current.Id == id then
			return
		end
		if current then
			current.Model:Destroy()
			active[p] = nil
		end
		local def = id and Pets.Defs[id]
		if def then
			active[p] = { Id = id, Model = buildPetModel(def), Placed = false, Seed = math.random() * 10 }
		end
	end

	local function watch(p: Player)
		refresh(p)
		p:GetAttributeChangedSignal("PetId"):Connect(function()
			refresh(p)
		end)
	end

	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		local entry = active[p]
		if entry then
			entry.Model:Destroy()
			active[p] = nil
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for p, entry in active do
			local character = p.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				-- PetMotion (change5): chalte waqt tez bob, owner kooday to hop, celebrate par chakkar
				local vel = root.AssemblyLinearVelocity
				local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
				entry.Move = (entry.Move or 0) + (math.clamp(speed / 12, 0, 1) - (entry.Move or 0)) * math.clamp(dt * 8, 0, 1)
				local bobWave = math.sin(t * (3 + entry.Move * 7) + entry.Seed)
				local bob = bobWave * (0.12 + entry.Move * 0.3)
				local tilt = bobWave * 0.08 * entry.Move
				local hop = 0
				if vel.Y > 6 and (entry.HopT == nil or entry.HopT >= 1) then
					entry.HopT = 0
				end
				if entry.HopT and entry.HopT < 1 then
					entry.HopT = math.min(1, entry.HopT + dt * 2.2)
					hop += math.sin(entry.HopT * math.pi) * 1.5
				end
				local spin = 0
				local cheerAge = os.clock() - (p:GetAttribute("PetCheer") or -10)
				if cheerAge >= 0 and cheerAge < 1.4 then
					hop += math.abs(math.sin(cheerAge * 9)) * 1.0
					spin = (cheerAge / 1.4) * math.pi * 4
				end
				local target = root.CFrame * CFrame.new(3, 0.2 + bob + hop, 3) * CFrame.Angles(tilt, spin, 0)
				if not entry.Placed then
					entry.Placed = true
					entry.Model:PivotTo(target)
					entry.Model.Parent = folder
				else
					entry.Model:PivotTo(entry.Model:GetPivot():Lerp(target, math.clamp(dt * 8, 0, 1)))
				end
			end
		end
	end)
end

-- ---------------------------------------------------------------
-- UI
-- ---------------------------------------------------------------
function PetUI.Init()
	startFollowing()

	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("PetState")
	local hatchRemote = remotes:WaitForChild("PetHatch")
	local equipRemote = remotes:WaitForChild("PetEquip")
	local hatchedRemote = remotes:WaitForChild("PetHatched")
	local requestRemote = remotes:WaitForChild("PetRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullPets"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = button(gui, "Pets", Color3.fromRGB(255, 150, 90))
	toggle.Position = UDim2.fromOffset(16, 180)
	toggle.Size = UDim2.fromOffset(110, 40)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(460, 430)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local baseScale = 1
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		baseScale = math.clamp(math.min(view.X / 500, view.Y / 470), 0.5, 1)
		scale.Scale = baseScale
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "Pets", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(120, 30)

	local summary = label(panel, "", 13, GOLD)
	summary.Position = UDim2.fromOffset(16, 40)
	summary.Size = UDim2.fromOffset(330, 18)

	local close = button(panel, "X", Color3.fromRGB(70, 70, 82), 16)
	close.TextColor3 = Color3.new(1, 1, 1)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)

	local eggsTab = button(panel, "Eggs", TAB_ON)
	eggsTab.Position = UDim2.fromOffset(16, 66)
	eggsTab.Size = UDim2.fromOffset(100, 30)
	local petsTab = button(panel, "My Pets", TAB_OFF)
	petsTab.TextColor3 = Color3.new(1, 1, 1)
	petsTab.Position = UDim2.fromOffset(124, 66)
	petsTab.Size = UDim2.fromOffset(100, 30)

	local function makeScroll()
		local s = Instance.new("ScrollingFrame")
		s.Position = UDim2.fromOffset(10, 104)
		s.Size = UDim2.new(1, -20, 1, -114)
		s.BackgroundTransparency = 1
		s.BorderSizePixel = 0
		s.ScrollBarThickness = 6
		s.CanvasSize = UDim2.new()
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		s.Parent = panel
		return s
	end
	local eggsFrame = makeScroll()
	local petsFrame = makeScroll()
	petsFrame.Visible = false

	local eggLayout = Instance.new("UIListLayout")
	eggLayout.Padding = UDim.new(0, 8)
	eggLayout.SortOrder = Enum.SortOrder.LayoutOrder
	eggLayout.Parent = eggsFrame

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(102, 104)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = petsFrame

	local function showTab(name: string)
		eggsFrame.Visible = name == "Eggs"
		petsFrame.Visible = name == "Pets"
		eggsTab.BackgroundColor3 = if name == "Eggs" then TAB_ON else TAB_OFF
		eggsTab.TextColor3 = if name == "Eggs" then Color3.fromRGB(20, 20, 20) else Color3.new(1, 1, 1)
		petsTab.BackgroundColor3 = if name == "Pets" then TAB_ON else TAB_OFF
		petsTab.TextColor3 = if name == "Pets" then Color3.fromRGB(20, 20, 20) else Color3.new(1, 1, 1)
	end
	eggsTab.Activated:Connect(function()
		showTab("Eggs")
	end)
	petsTab.Activated:Connect(function()
		showTab("Pets")
	end)

	-- Egg cards (static: the odds are always visible)
	for order, eggId in Pets.EggOrder do
		local egg = Pets.Eggs[eggId]
		local card = Instance.new("Frame")
		card.LayoutOrder = order
		card.Size = UDim2.new(1, -8, 0, 40 + #egg.Odds * 17 + 12)
		card.BackgroundColor3 = CARD
		card.Parent = eggsFrame
		corner(card, 10)

		local name = label(card, egg.Name, 17, Color3.new(1, 1, 1))
		name.Position = UDim2.fromOffset(12, 8)
		name.Size = UDim2.fromOffset(200, 22)

		local price = label(card, `{egg.Price} {string.lower(egg.Currency)}`, 13, GOLD)
		price.Position = UDim2.fromOffset(12, 30)
		price.Size = UDim2.fromOffset(200, 16)

		for i, entry in egg.Odds do
			local def = Pets.Defs[entry.Id]
			local line = label(
				card,
				`{def.Name} ({def.Rarity}): {Pets.Percent(egg, entry)}%   +{math.floor(def.Bonus * 100)}% coins`,
				12,
				Pets.Rarities[def.Rarity].Color,
				Enum.Font.Gotham
			)
			line.Position = UDim2.fromOffset(12, 40 + i * 17 - 6)
			line.Size = UDim2.new(1, -140, 0, 16)
		end

		local hatch = button(card, "Hatch!", GREEN, 16)
		hatch.AnchorPoint = Vector2.new(1, 0.5)
		hatch.Position = UDim2.new(1, -12, 0.5, 0)
		hatch.Size = UDim2.fromOffset(100, 44)
		hatch.Activated:Connect(function()
			hatchRemote:FireServer(eggId)
		end)
	end

	-- Collection (rebuilt on every state update)
	local state = nil
	local function renderPets()
		if not state then
			return
		end
		for _, child in petsFrame:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		summary.Text = `Pets {#state.Owned}/{state.Max}    Coin bonus: +{math.floor(state.Bonus * 100 + 0.5)}%`
		for index, petId in state.Owned do
			local def = Pets.Defs[petId]
			if def then
				local rarity = Pets.Rarities[def.Rarity]
				local cell = Instance.new("Frame")
				cell.LayoutOrder = index
				cell.BackgroundColor3 = CARD
				cell.Parent = petsFrame
				corner(cell, 10)
				local stroke = Instance.new("UIStroke")
				stroke.Color = if state.Equipped == index then GOLD else rarity.Color
				stroke.Thickness = if state.Equipped == index then 3 else 1
				stroke.Parent = cell

				local dot = Instance.new("Frame")
				dot.AnchorPoint = Vector2.new(0.5, 0)
				dot.Position = UDim2.new(0.5, 0, 0, 8)
				dot.Size = UDim2.fromOffset(26, 26)
				dot.BackgroundColor3 = def.Color
				dot.Parent = cell
				corner(dot, 13)

				local n = label(cell, def.Name, 13, rarity.Color)
				n.Position = UDim2.fromOffset(0, 38)
				n.Size = UDim2.new(1, 0, 0, 16)
				n.TextXAlignment = Enum.TextXAlignment.Center
				local b = label(cell, `+{math.floor(def.Bonus * 100)}% coins`, 11, Color3.fromRGB(200, 200, 210), Enum.Font.Gotham)
				b.Position = UDim2.fromOffset(0, 54)
				b.Size = UDim2.new(1, 0, 0, 14)
				b.TextXAlignment = Enum.TextXAlignment.Center

				local equip = button(cell, if state.Equipped == index then "Unequip" else "Equip", if state.Equipped == index then GREY else GREEN, 12)
				equip.AnchorPoint = Vector2.new(0.5, 1)
				equip.Position = UDim2.new(0.5, 0, 1, -6)
				equip.Size = UDim2.new(1, -16, 0, 26)
				equip.Activated:Connect(function()
					equipRemote:FireServer(index)
				end)
			end
		end
	end

	stateRemote.OnClientEvent:Connect(function(data)
		state = data
		renderPets()
	end)

	-- Hatch popup
	local popup = Instance.new("Frame")
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.fromScale(0.5, 0.4)
	popup.Size = UDim2.fromOffset(320, 130)
	popup.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	popup.Visible = false
	popup.ZIndex = 10
	popup.Parent = gui
	corner(popup, 16)
	local popupStroke = Instance.new("UIStroke")
	popupStroke.Thickness = 3
	popupStroke.Parent = popup
	local popupScale = Instance.new("UIScale")
	popupScale.Parent = popup
	local popupTitle = label(popup, "", 24, Color3.new(1, 1, 1))
	popupTitle.Position = UDim2.fromOffset(0, 18)
	popupTitle.Size = UDim2.new(1, 0, 0, 34)
	popupTitle.TextXAlignment = Enum.TextXAlignment.Center
	popupTitle.ZIndex = 11
	local popupSub = label(popup, "", 16, GOLD)
	popupSub.Position = UDim2.fromOffset(0, 62)
	popupSub.Size = UDim2.new(1, 0, 0, 22)
	popupSub.TextXAlignment = Enum.TextXAlignment.Center
	popupSub.ZIndex = 11
	local popupToken = 0

	hatchedRemote.OnClientEvent:Connect(function(petId)
		local def = Pets.Defs[petId]
		if not def then
			return
		end
		local rarity = Pets.Rarities[def.Rarity]
		popupTitle.Text = `You got {def.Name}!`
		popupTitle.TextColor3 = rarity.Color
		popupSub.Text = `{def.Rarity}  -  +{math.floor(def.Bonus * 100)}% coins`
		popupStroke.Color = rarity.Color
		popup.Visible = true
		popupScale.Scale = 0.4
		TweenService:Create(popupScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = math.max(0.6, baseScale) }):Play()
		popupToken += 1
		local mine = popupToken
		task.delay(3.5, function()
			if popupToken == mine then
				popup.Visible = false
			end
		end)
	end)

	local open = false
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		open = panel.Visible
	end)
	local function setOpen(value: boolean)
		open = value
		panel.Visible = value
		if value then
			requestRemote:FireServer()
			scale.Scale = baseScale * 0.85
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)

	requestRemote:FireServer()
end

return PetUI