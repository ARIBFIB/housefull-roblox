--!nonstrict
-- QuestUI: "Quests" button (bottom row) + panel with 3 daily quests, progress bars and Claim buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local QuestUI = {}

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

local function formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end

function QuestUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("QuestState")
	local claimRemote = remotes:WaitForChild("QuestClaim")
	local requestRemote = remotes:WaitForChild("QuestRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullQuests"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = Instance.new("TextButton")
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 574, 1, -16)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(120, 170, 255)
	toggle.Text = "Quests"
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
	panel.Size = UDim2.fromOffset(440, 340)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local baseScale = 1
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		baseScale = math.clamp(math.min(view.X / 480, view.Y / 380), 0.5, 1)
		scale.Scale = baseScale
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "Daily Quests", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(300, 30)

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

	local rows = {}
	for i = 1, 3 do
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(12, 54 + (i - 1) * 74)
		row.Size = UDim2.new(1, -24, 0, 68)
		row.BackgroundColor3 = CARD
		row.Parent = panel
		corner(row, 10)

		local name = label(row, "", 15, Color3.new(1, 1, 1))
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -130, 0, 20)

		local barBack = Instance.new("Frame")
		barBack.Position = UDim2.fromOffset(12, 30)
		barBack.Size = UDim2.new(1, -140, 0, 14)
		barBack.BackgroundColor3 = Color3.fromRGB(55, 58, 72)
		barBack.Parent = row
		corner(barBack, 7)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		fill.BackgroundColor3 = GREEN
		fill.Parent = barBack
		corner(fill, 7)

		local count = label(barBack, "", 11, Color3.new(1, 1, 1))
		count.Size = UDim2.fromScale(1, 1)
		count.TextXAlignment = Enum.TextXAlignment.Center
		count.ZIndex = 2

		local reward = label(row, "", 12, GOLD)
		reward.Position = UDim2.fromOffset(12, 47)
		reward.Size = UDim2.new(1, -130, 0, 16)

		local claim = Instance.new("TextButton")
		claim.AnchorPoint = Vector2.new(1, 0.5)
		claim.Position = UDim2.new(1, -10, 0.5, 0)
		claim.Size = UDim2.fromOffset(96, 40)
		claim.BackgroundColor3 = GREY
		claim.Text = "..."
		claim.Font = Enum.Font.GothamBold
		claim.TextSize = 14
		claim.TextColor3 = Color3.fromRGB(15, 30, 20)
		claim.Parent = row
		corner(claim, 8)

		claim.Activated:Connect(function()
			claimRemote:FireServer(i)
		end)

		rows[i] = { Name = name, Fill = fill, Count = count, Reward = reward, Claim = claim }
	end

	local footer = label(panel, "", 13, Color3.fromRGB(200, 200, 210), Enum.Font.Gotham)
	footer.Position = UDim2.new(0, 16, 1, -50)
	footer.Size = UDim2.new(1, -32, 0, 40)
	footer.TextWrapped = true

	local state = nil
	local deadline = 0

	local function render()
		if not state then
			return
		end
		local anyReady = false
		for i, quest in state.Quests do
			local row = rows[i]
			local ratio = math.clamp(quest.Progress / quest.Goal, 0, 1)
			TweenService:Create(row.Fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(ratio, 1) }):Play()
			row.Name.Text = quest.Title
			row.Count.Text = `{quest.Progress} / {quest.Goal}`
			local text = `+{quest.Coins} coins`
			if quest.Gems > 0 then
				text ..= `  +{quest.Gems} gems`
			end
			row.Reward.Text = text
			if quest.Claimed then
				row.Claim.Text = "Claimed"
				row.Claim.BackgroundColor3 = GREY
				row.Claim.Active = false
			elseif quest.Progress >= quest.Goal then
				row.Claim.Text = "Claim!"
				row.Claim.BackgroundColor3 = GREEN
				row.Claim.Active = true
				anyReady = true
			else
				row.Claim.Text = "In progress"
				row.Claim.BackgroundColor3 = GREY
				row.Claim.Active = false
			end
		end
		dot.Visible = anyReady
		local bonus = if state.BonusClaimed then "Bonus gems collected!" else `Finish all 3 for +{state.BonusGems} bonus gems.`
		footer.Text = `{bonus}\nNew quests in {formatTime(deadline - os.clock())}`
	end

	local open = false
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		open = panel.Visible
	end)
	local function setOpen(value: boolean)
		open = value
		panel.Visible = value
		if value then
			scale.Scale = baseScale * 0.85
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
		end
	end

	stateRemote.OnClientEvent:Connect(function(data)
		state = data
		deadline = os.clock() + data.SecondsLeft
		render()
	end)

	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)

	-- Countdown; at midnight (UTC) ask the server for the new quests
	task.spawn(function()
		while gui.Parent do
			task.wait(0.5)
			if state then
				if os.clock() >= deadline then
					deadline = os.clock() + 5
					requestRemote:FireServer()
				end
				render()
			end
		end
	end)

	requestRemote:FireServer()
end

return QuestUI