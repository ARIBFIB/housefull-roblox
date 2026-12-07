--!nonstrict
-- SkillUI (change4): "Skills" panel. Sab numbers server (SkillState) aur shared/Skills.luau se aate hain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Skills = require(ReplicatedStorage.Shared.Skills)

local SkillUI = {}

local ROW_HEIGHT = 74

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Theme.Font.Bold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

function SkillUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SkillState")
	local buyRemote = remotes:WaitForChild("SkillBuy")
	local respecRemote = remotes:WaitForChild("SkillRespec")
	local requestRemote = remotes:WaitForChild("SkillRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSkills"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar is button ko apni bar me le jayega
	local toggle = Instance.new("TextButton")
	toggle.Text = "Skills"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.BackgroundColor3 = Color3.fromRGB(190, 160, 255)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "SkillPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 540)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Skills", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.4, 0, 0, 30)

	local pointsLabel = label(panel, "Skill points: 0", 16, Theme.Colors.Accent)
	pointsLabel.TextXAlignment = Enum.TextXAlignment.Right
	pointsLabel.Position = UDim2.new(1, -60, 0, 14)
	pointsLabel.Size = UDim2.new(0.5, 0, 0, 24)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.Text = "X"
	close.Font = Theme.Font.Bold
	close.TextSize = 16
	close.TextColor3 = Color3.fromRGB(20, 20, 20)
	close.BackgroundColor3 = Theme.Colors.Bad
	close.Parent = panel
	corner(close, 8)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(12, 54)
	scroll.Size = UDim2.new(1, -24, 1, -118)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = scroll

	local rows = {}
	local order = 0

	for _, branch in Skills.Branches do
		order += 1
		local header = label(scroll, `{branch.Name}  -  {branch.Desc}`, 15, branch.Color)
		header.LayoutOrder = order
		header.Size = UDim2.new(1, -8, 0, 24)

		for _, def in Skills.List do
			if def.Branch == branch.Id then
				order += 1
				local row = Instance.new("Frame")
				row.LayoutOrder = order
				row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
				row.BackgroundColor3 = Theme.Colors.PanelAlt
				row.Parent = scroll
				corner(row, 10)

				local name = label(row, def.Name, 17, Theme.Colors.Text)
				name.Position = UDim2.fromOffset(12, 6)
				name.Size = UDim2.new(1, -110, 0, 22)

				local desc = label(row, def.Desc, 12, Theme.Colors.Muted, Theme.Font.Regular)
				desc.Position = UDim2.fromOffset(12, 28)
				desc.Size = UDim2.new(1, -110, 0, 16)

				local effect = label(row, "", 13, Theme.Colors.Good)
				effect.Position = UDim2.fromOffset(12, 48)
				effect.Size = UDim2.new(1, -110, 0, 18)

				local buy = Instance.new("TextButton")
				buy.AnchorPoint = Vector2.new(1, 0.5)
				buy.Position = UDim2.new(1, -10, 0.5, 0)
				buy.Size = UDim2.fromOffset(86, 54)
				buy.Font = Theme.Font.Bold
				buy.TextSize = 14
				buy.TextColor3 = Color3.fromRGB(20, 20, 20)
				buy.Parent = row
				corner(buy, 8)

				buy.Activated:Connect(function()
					buyRemote:FireServer(def.Id)
				end)

				rows[def.Id] = { row = row, name = name, effect = effect, buy = buy }
			end
		end
	end

	local respec = Instance.new("TextButton")
	respec.AnchorPoint = Vector2.new(0.5, 1)
	respec.Position = UDim2.new(0.5, 0, 1, -12)
	respec.Size = UDim2.new(1, -24, 0, 40)
	respec.Font = Theme.Font.Bold
	respec.TextSize = 14
	respec.TextColor3 = Color3.fromRGB(20, 20, 20)
	respec.BackgroundColor3 = Theme.Colors.Neutral
	respec.Parent = panel
	corner(respec, 8)

	local ranks = {}
	local lastRanks = nil
	local points = 0
	local respecs = 0
	local armed = false
	local armToken = 0

	local function refresh()
		pointsLabel.Text = `Skill points: {points}`
		toggle.Text = points > 0 and `Skills ({points})` or "Skills"
		for _, def in Skills.List do
			local r = rows[def.Id]
			local rank = ranks[def.Id] or 0
			r.name.Text = `{def.Name}  (Rank {rank}/{def.Max})`
			if rank >= def.Max then
				r.effect.Text = `Now: {Skills.Text(def, rank)}  (MAX)`
				r.buy.Text = "MAX"
				r.buy.BackgroundColor3 = Theme.Colors.Neutral
			else
				r.effect.Text = `{Skills.Text(def, rank)}  >>  {Skills.Text(def, rank + 1)}`
				local cost = Skills.RankCost(rank + 1)
				if points >= cost then
					r.buy.Text = `Learn\n{cost} pt`
					r.buy.BackgroundColor3 = Theme.Colors.Good
				else
					r.buy.Text = `Need\n{cost} pt`
					r.buy.BackgroundColor3 = Theme.Colors.Bad
				end
			end
		end
		if armed then
			respec.Text = "Tap again to confirm reset"
		elseif respecs == 0 then
			respec.Text = "Reset skills (free once)"
		else
			respec.Text = `Reset skills ({Skills.RespecGems} gems)`
		end
	end

	local function flash(id)
		local r = rows[id]
		if not r then
			return
		end
		r.row.BackgroundColor3 = Theme.Colors.Good
		TweenService:Create(r.row, TweenInfo.new(0.6), { BackgroundColor3 = Theme.Colors.PanelAlt }):Play()
	end

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" or type(state.Ranks) ~= "table" then
			return
		end
		ranks = state.Ranks
		points = tonumber(state.Points) or 0
		respecs = tonumber(state.Respecs) or 0
		if lastRanks then
			for _, def in Skills.List do
				if (ranks[def.Id] or 0) > (lastRanks[def.Id] or 0) then
					flash(def.Id)
				end
			end
		end
		lastRanks = table.clone(ranks)
		refresh()
	end)

	respec.Activated:Connect(function()
		if not armed then
			armed = true
			armToken += 1
			local token = armToken
			refresh()
			task.delay(3, function()
				if armToken == token then
					armed = false
					refresh()
				end
			end)
			return
		end
		armed = false
		armToken += 1
		respecRemote:FireServer()
		refresh()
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

	refresh()
	requestRemote:FireServer()
end

return SkillUI
