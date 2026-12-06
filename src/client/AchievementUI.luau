--!nonstrict
-- AchievementUI: "Trophies" button (top-left) + scrolling list of achievements with Claim buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AchievementUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local CARD = Color3.fromRGB(32, 34, 44)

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

function AchievementUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("AchievementState")
	local claimRemote = remotes:WaitForChild("AchievementClaim")
	local requestRemote = remotes:WaitForChild("AchievementRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullAchievements"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = Instance.new("TextButton")
	toggle.Position = UDim2.fromOffset(16, 130)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(190, 140, 255)
	toggle.Text = "Trophies"
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.Parent = gui
	corner(toggle, 8)

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -4, 0, 4)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromRGB(230, 50, 50)
	dot.Visible = false
	dot.Parent = toggle
	corner(dot, 7)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 400)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local baseScale = 1
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		baseScale = math.clamp(math.min(view.X / 480, view.Y / 440), 0.5, 1)
		scale.Scale = baseScale
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "Trophies", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(200, 30)

	local summary = label(panel, "", 13, GOLD)
	summary.Position = UDim2.fromOffset(16, 40)
	summary.Size = UDim2.fromOffset(300, 18)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.BackgroundColor3 = Color3.fromRGB(70, 70, 82)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 16
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = panel
	corner(close, 8)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(10, 66)
	list.Size = UDim2.new(1, -20, 1, -76)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows = {} -- [id] = row parts, created once

	local function makeRow(id: string)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 64)
		row.BackgroundColor3 = CARD
		row.Parent = list
		corner(row, 10)

		local name = label(row, "", 15, Color3.new(1, 1, 1))
		name.Position = UDim2.fromOffset(12, 5)
		name.Size = UDim2.new(1, -130, 0, 18)

		local desc = label(row, "", 12, Color3.fromRGB(190, 190, 200), Enum.Font.Gotham)
		desc.Position = UDim2.fromOffset(12, 23)
		desc.Size = UDim2.new(1, -130, 0, 16)

		local barBack = Instance.new("Frame")
		barBack.Position = UDim2.fromOffset(12, 42)
		barBack.Size = UDim2.new(1, -150, 0, 12)
		barBack.BackgroundColor3 = Color3.fromRGB(55, 58, 72)
		barBack.Parent = row
		corner(barBack, 6)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		fill.BackgroundColor3 = GREEN
		fill.Parent = barBack
		corner(fill, 6)

		local count = label(barBack, "", 10, Color3.new(1, 1, 1))
		count.Size = UDim2.fromScale(1, 1)
		count.TextXAlignment = Enum.TextXAlignment.Center
		count.ZIndex = 2

		local reward = label(row, "", 11, GOLD)
		reward.AnchorPoint = Vector2.new(1, 0)
		reward.Position = UDim2.new(1, -10, 0, 4)
		reward.Size = UDim2.fromOffset(100, 14)
		reward.TextXAlignment = Enum.TextXAlignment.Right

		local claim = Instance.new("TextButton")
		claim.AnchorPoint = Vector2.new(1, 0)
		claim.Position = UDim2.new(1, -10, 0, 22)
		claim.Size = UDim2.fromOffset(100, 34)
		claim.Font = Enum.Font.GothamBold
		claim.TextSize = 13
		claim.TextColor3 = Color3.fromRGB(15, 30, 20)
		claim.Parent = row
		corner(claim, 8)
		claim.Activated:Connect(function()
			claimRemote:FireServer(id)
		end)

		rows[id] = { Frame = row, Name = name, Desc = desc, Fill = fill, Count = count, Reward = reward, Claim = claim }
		return rows[id]
	end

	local function render(state)
		local anyReady = false
		local doneCount = 0
		for index, a in state do
			local row = rows[a.Id] or makeRow(a.Id)
			local ready = (not a.Claimed) and a.Value >= a.Goal
			if a.Claimed then
				doneCount += 1
			end
			anyReady = anyReady or ready

			row.Name.Text = a.Title
			row.Desc.Text = a.Desc
			row.Count.Text = `{a.Value} / {a.Goal}`
			TweenService:Create(row.Fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(a.Value / a.Goal, 0, 1), 1) }):Play()

			local text = `+{a.Coins} coins`
			if a.Gems > 0 then
				text = `+{a.Coins}c +{a.Gems} gems`
			end
			row.Reward.Text = text

			if a.Claimed then
				row.Claim.Text = "Claimed"
				row.Claim.BackgroundColor3 = GREY
				row.Claim.Active = false
			elseif ready then
				row.Claim.Text = "Claim!"
				row.Claim.BackgroundColor3 = GREEN
				row.Claim.Active = true
			else
				row.Claim.Text = "In progress"
				row.Claim.BackgroundColor3 = GREY
				row.Claim.Active = false
			end

			-- Ready first, then in progress, then claimed (original order kept inside each group)
			local group = if ready then 0 elseif a.Claimed then 2000 else 1000
			row.Frame.LayoutOrder = group + index
		end
		dot.Visible = anyReady
		summary.Text = `{doneCount} of {#state} claimed`
	end

	local open = false
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		open = panel.Visible
	end)
	local function setOpen(value: boolean)
		open = value
		panel.Visible = value
		if value then
			requestRemote:FireServer() -- house level / rebirth may have changed since the last push
			scale.Scale = baseScale * 0.85
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
		end
	end

	stateRemote.OnClientEvent:Connect(render)
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)

	requestRemote:FireServer()
end

return AchievementUI