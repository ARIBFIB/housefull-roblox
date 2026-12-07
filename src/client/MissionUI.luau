--!nonstrict
-- MissionUI (change5): "Missions" panel (Story + Weekly) aur Milestone Reveal banner.
-- Sab numbers server (MissionState) se aate hain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)

local MissionUI = {}

local CARD_HEIGHT = 80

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

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	local days = seconds // 86400
	local hours = (seconds % 86400) // 3600
	local minutes = (seconds % 3600) // 60
	if days > 0 then
		return `{days}d {hours}h`
	end
	return `{hours}h {minutes}m`
end

local function rewardText(coins, gems)
	local text = `Reward: {coins} coins`
	if gems and gems > 0 then
		text ..= ` + {gems} gems`
	end
	return text
end

function MissionUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("MissionState")
	local claimRemote = remotes:WaitForChild("MissionClaim")
	local requestRemote = remotes:WaitForChild("MissionRequest")
	local milestoneRemote = remotes:WaitForChild("MissionMilestone")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullMissions"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar is button ko apni bar me le jayega
	local toggle = Instance.new("TextButton")
	toggle.Text = "Missions"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.BackgroundColor3 = Color3.fromRGB(255, 170, 120)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "MissionPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 540)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Missions", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.5, 0, 0, 30)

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
	scroll.Size = UDim2.new(1, -24, 1, -66)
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

	-- Milestone Reveal banner (panel band ho tab bhi dikhta hai)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.28)
	banner.Size = UDim2.fromOffset(380, 120)
	banner.BackgroundColor3 = Theme.Colors.Panel
	banner.Visible = false
	banner.ZIndex = 20
	banner.Parent = gui
	corner(banner, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.Accent
	stroke.Thickness = 3
	stroke.Parent = banner

	local bannerTitle = label(banner, "MILESTONE!", 28, Theme.Colors.Accent, Theme.Font.Black)
	bannerTitle.TextXAlignment = Enum.TextXAlignment.Center
	bannerTitle.Position = UDim2.fromOffset(0, 10)
	bannerTitle.Size = UDim2.new(1, 0, 0, 34)
	bannerTitle.ZIndex = 21
	local bannerText = label(banner, "", 16, Theme.Colors.Text)
	bannerText.TextXAlignment = Enum.TextXAlignment.Center
	bannerText.Position = UDim2.fromOffset(8, 50)
	bannerText.Size = UDim2.new(1, -16, 0, 26)
	bannerText.ZIndex = 21
	local bannerReward = label(banner, "", 15, Theme.Colors.Good)
	bannerReward.TextXAlignment = Enum.TextXAlignment.Center
	bannerReward.Position = UDim2.fromOffset(8, 80)
	bannerReward.Size = UDim2.new(1, -16, 0, 24)
	bannerReward.ZIndex = 21

	local bannerToken = 0
	milestoneRemote.OnClientEvent:Connect(function(info)
		if type(info) ~= "table" then
			return
		end
		bannerToken += 1
		local token = bannerToken
		bannerTitle.Text = `MILESTONE {info.Step}/{info.Total}!`
		bannerText.Text = tostring(info.Title or "")
		bannerReward.Text = rewardText(tonumber(info.Coins) or 0, tonumber(info.Gems) or 0)
		banner.Size = UDim2.fromOffset(300, 96)
		banner.Visible = true
		TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 120) }):Play()
		task.delay(3.5, function()
			if bannerToken == token then
				banner.Visible = false
			end
		end)
	end)

	local state = nil
	local stateTime = 0
	local weeklyHeader = nil

	local function addHeader(order, text, color)
		local header = label(scroll, text, 15, color)
		header.LayoutOrder = order
		header.Size = UDim2.new(1, -8, 0, 24)
		return header
	end

	-- Ek mission card. onClaim nil ho to button nahi dabta.
	local function addCard(order, name, progress, goal, coins, gems, claimed, onClaim)
		local card = Instance.new("Frame")
		card.LayoutOrder = order
		card.Size = UDim2.new(1, -8, 0, CARD_HEIGHT)
		card.BackgroundColor3 = Theme.Colors.PanelAlt
		card.Parent = scroll
		corner(card, 10)

		local nameLabel = label(card, name, 16, Theme.Colors.Text)
		nameLabel.Position = UDim2.fromOffset(12, 6)
		nameLabel.Size = UDim2.new(1, -110, 0, 22)

		local rewardLabel = label(card, rewardText(coins, gems), 12, Theme.Colors.Good, Theme.Font.Regular)
		rewardLabel.Position = UDim2.fromOffset(12, 28)
		rewardLabel.Size = UDim2.new(1, -110, 0, 16)

		local barBack = Instance.new("Frame")
		barBack.Position = UDim2.fromOffset(12, 54)
		barBack.Size = UDim2.new(1, -118, 0, 10)
		barBack.BackgroundColor3 = Theme.Colors.Panel
		barBack.Parent = card
		corner(barBack, 5)

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.fromScale(math.clamp(progress / math.max(1, goal), 0, 1), 1)
		barFill.BackgroundColor3 = Theme.Colors.Accent
		barFill.Parent = barBack
		corner(barFill, 5)

		local progressLabel = label(card, `{progress}/{goal}`, 11, Theme.Colors.Muted, Theme.Font.Regular)
		progressLabel.Position = UDim2.fromOffset(12, 64)
		progressLabel.Size = UDim2.new(1, -118, 0, 14)

		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -10, 0.5, 0)
		button.Size = UDim2.fromOffset(86, 54)
		button.Font = Theme.Font.Bold
		button.TextSize = 14
		button.TextColor3 = Color3.fromRGB(20, 20, 20)
		button.Parent = card
		corner(button, 8)

		if claimed then
			button.Text = "Done"
			button.BackgroundColor3 = Theme.Colors.Neutral
		elseif progress >= goal then
			button.Text = "Claim"
			button.BackgroundColor3 = Theme.Colors.Good
			button.Activated:Connect(onClaim)
		else
			button.Text = `{progress}/{goal}`
			button.BackgroundColor3 = Theme.Colors.Neutral
		end
	end

	local function rebuild()
		for _, child in scroll:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		weeklyHeader = nil
		if not state then
			return
		end
		local order = 0

		-- Story
		order += 1
		local story = state.Story
		addHeader(order, `Story  -  step {math.min(story.Step, story.Total)}/{story.Total}`, Color3.fromRGB(190, 160, 255))
		order += 1
		if story.Done then
			local done = label(scroll, "All story missions complete. Great job!", 14, Theme.Colors.Good)
			done.LayoutOrder = order
			done.Size = UDim2.new(1, -8, 0, 30)
		else
			addCard(order, story.Title, story.Progress, story.Goal, story.Coins, story.Gems, false, function()
				claimRemote:FireServer("S")
			end)
			if story.NextTitle then
				order += 1
				local nextLabel = label(scroll, `Next: {story.NextTitle}`, 12, Theme.Colors.Muted, Theme.Font.Regular)
				nextLabel.LayoutOrder = order
				nextLabel.Size = UDim2.new(1, -8, 0, 18)
			end
		end

		-- Weekly
		order += 1
		weeklyHeader = addHeader(order, "", Theme.Colors.Accent)
		for i, quest in state.Weekly do
			order += 1
			addCard(order, quest.Title, quest.Progress, quest.Goal, quest.Coins, quest.Gems, quest.Claimed, function()
				claimRemote:FireServer("W", i)
			end)
		end
		order += 1
		local bonus = label(scroll, state.WeeklyBonusClaimed and "Weekly bonus claimed" or `Claim all 3 weekly quests for +{state.WeeklyBonusGems} gems`, 13, Theme.Colors.Muted, Theme.Font.Regular)
		bonus.LayoutOrder = order
		bonus.Size = UDim2.new(1, -8, 0, 20)
	end

	local function updateTimer()
		if weeklyHeader and state then
			local left = state.SecondsLeft - (os.clock() - stateTime)
			weeklyHeader.Text = `Weekly  -  resets in {formatTime(left)}`
		end
	end

	stateRemote.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" or type(data.Weekly) ~= "table" or type(data.Story) ~= "table" then
			return
		end
		state = data
		stateTime = os.clock()
		local count = tonumber(data.Claimable) or 0
		toggle.Text = count > 0 and `Missions ({count})` or "Missions"
		rebuild()
		updateTimer()
	end)

	task.spawn(function()
		while true do
			task.wait(30)
			if panel.Visible then
				updateTimer()
			end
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

return MissionUI
