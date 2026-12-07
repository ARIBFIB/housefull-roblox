--!nonstrict
-- PetFusionUI (change35): "Fusion" button + panel. Same-rarity pets ko agli rarity ke pet me badlo. Server faisla karta hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage.Shared.Pets)

local PetFusionUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREY = Color3.fromRGB(90, 90, 100)
local MUTED = Color3.fromRGB(170, 175, 190)
local ROW = Color3.fromRGB(42, 45, 56)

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
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

function PetFusionUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("PetState")
	local requestRemote = remotes:WaitForChild("PetRequest")
	local fuseRemote = remotes:WaitForChild("PetFuse")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullFusion"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Pehla TextButton = menu bar ka toggle
	local toggle = Instance.new("TextButton")
	toggle.Name = "FusionToggle"
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(200, 140, 255)
	toggle.Text = "Fusion"
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "FusionPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 400)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Pet Fusion", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 30)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(30, 30)
	close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 16
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = panel
	corner(close, 8)

	local intro = label(panel, "Fuse same-rarity pets into one pet of the next rarity. Your equipped pet is used last.", 12, MUTED, Enum.Font.Gotham)
	intro.TextWrapped = true
	intro.TextTruncate = Enum.TextTruncate.None
	intro.Position = UDim2.fromOffset(16, 44)
	intro.Size = UDim2.new(1, -32, 0, 32)

	local rows = {}
	for index, rarity in Pets.Fusion.Order do
		local rule = Pets.Fusion.Rules[rarity]
		local color = Pets.Rarities[rarity].Color

		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(16, 84 + (index - 1) * 100)
		row.Size = UDim2.new(1, -32, 0, 92)
		row.BackgroundColor3 = ROW
		row.Parent = panel
		corner(row, 10)

		local head = label(row, `{rule.Count} {rarity} pets  ->  1 {rule.Next} pet`, 16, color)
		head.Position = UDim2.fromOffset(12, 8)
		head.Size = UDim2.new(1, -24, 0, 22)

		local names = {}
		for _, id in Pets.FusionTargets(rarity) do
			table.insert(names, Pets.Defs[id].Name)
		end
		local result = label(row, `Result (equal chance): {table.concat(names, ", ")}`, 12, MUTED, Enum.Font.Gotham)
		result.Position = UDim2.fromOffset(12, 32)
		result.Size = UDim2.new(1, -24, 0, 18)

		local info = label(row, "", 13, Color3.new(1, 1, 1), Enum.Font.Gotham)
		info.Position = UDim2.fromOffset(12, 60)
		info.Size = UDim2.new(0.55, 0, 0, 22)

		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.new(1, -10, 1, -8)
		button.Size = UDim2.fromOffset(150, 32)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 14
		button.TextColor3 = Color3.fromRGB(20, 20, 20)
		button.Parent = row
		corner(button, 8)

		button.Activated:Connect(function()
			fuseRemote:FireServer(rarity)
		end)

		rows[rarity] = { Button = button, Info = info, Rule = rule }
	end

	local function refresh(owned)
		local counts = {}
		for _, id in owned do
			local def = Pets.Defs[id]
			if def then
				counts[def.Rarity] = (counts[def.Rarity] or 0) + 1
			end
		end
		for rarity, r in rows do
			local have = counts[rarity] or 0
			r.Info.Text = `You have {have}   Fee: {commas(r.Rule.Fee)} coins`
			r.Button.Text = `Fuse ({have}/{r.Rule.Count})`
			r.Button.BackgroundColor3 = if have >= r.Rule.Count then GOLD else GREY
		end
	end

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) == "table" and type(state.Owned) == "table" then
			refresh(state.Owned)
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	requestRemote:FireServer()
end

return PetFusionUI