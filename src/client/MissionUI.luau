--!nonstrict
-- MissionUI (change10): "Missions" panel (Story + Weekly tabs) aur Milestone Reveal banner, ab UIKit design system se.
-- Sab numbers server (MissionState) se aate hain. Tab par laal nuqta = us tab me claim karne layak mission hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIKit = require(script.Parent.UIKit)
local Sfx = require(script.Parent.Sfx)

local MissionUI = {}

local CARD_HEIGHT = 84
local GAP = Theme.Space.S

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

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "MissionsToggle", Text = "Missions", Variant = "Success" })

	local panel, content = UIKit.Panel(gui, {
		Name = "MissionPanel",
		Title = "Missions",
		Size = UDim2.fromOffset(440, 540),
	})

	local activeTab = "story"
	local rebuild = nil -- neeche banta hai (Tabs ka OnChanged ise bulata hai)
	local state = nil
	local stateTime = 0
	local weeklyHeader = nil

	local tabs = UIKit.Tabs(content, {
		Tabs = {
			{ Id = "story", Text = "Story" },
			{ Id = "weekly", Text = "Weekly" },
		},
		Active = "story",
		OnChanged = function(id)
			activeTab = id
			rebuild()
		end,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(0, Theme.Button.HeightCompact + GAP)
	scroll.Size = UDim2.new(1, 0, 1, -(Theme.Button.HeightCompact + GAP))
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = content

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = scroll

	-- Milestone Reveal banner (panel band ho tab bhi dikhta hai)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.28)
	banner.Size = UDim2.fromOffset(380, 120)
	banner.BackgroundColor3 = Theme.Colors.Surface
	banner.Visible = false
	banner.ZIndex = 20
	banner.Parent = gui
	UIKit.Corner(banner, Theme.Radii.Lg)
	UIKit.Stroke(banner, Theme.Colors.Accent, 3, 0)

	local bannerTitle = UIKit.Text(banner, "MILESTONE!", "Heading", Theme.Colors.Accent)
	bannerTitle.TextXAlignment = Enum.TextXAlignment.Center
	bannerTitle.Position = UDim2.fromOffset(0, 10)
	bannerTitle.Size = UDim2.new(1, 0, 0, 34)
	bannerTitle.ZIndex = 21
	local bannerText = UIKit.Text(banner, "", "Section", Theme.Colors.Text)
	bannerText.TextXAlignment = Enum.TextXAlignment.Center
	bannerText.Position = UDim2.fromOffset(8, 50)
	bannerText.Size = UDim2.new(1, -16, 0, 26)
	bannerText.ZIndex = 21
	local bannerReward = UIKit.Text(banner, "", "Sub", Theme.Colors.Success)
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
		Sfx.Play("Unlock")
		TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 120) }):Play()
		task.delay(3.5, function()
			if bannerToken == token then
				banner.Visible = false
			end
		end)
	end)

	local function addHeader(order, text, color)
		local header = UIKit.Text(scroll, text, "Sub", color)
		header.LayoutOrder = order
		header.Size = UDim2.new(1, -8, 0, 24)
		return header
	end

	local function addNote(order, text, color)
		local note = UIKit.Text(scroll, text, "Desc", color or Theme.Colors.Muted)
		note.LayoutOrder = order
		note.Size = UDim2.new(1, -8, 0, 20)
		return note
	end

	-- Ek mission card. onClaim: Claim dabane par.
	local function addCard(order, name, progress, goal, coins, gems, claimed, onClaim)
		local card = UIKit.Card(scroll, { Name = "Mission", Height = CARD_HEIGHT, LayoutOrder = order })
		card.Size = UDim2.new(1, -8, 0, CARD_HEIGHT)

		local nameLabel = UIKit.Text(card, name, "Item")
		nameLabel.Position = UDim2.fromOffset(12, 6)
		nameLabel.Size = UDim2.new(1, -110, 0, 22)

		local rewardLabel = UIKit.Text(card, rewardText(coins, gems), "Desc", Theme.Colors.Success)
		rewardLabel.Position = UDim2.fromOffset(12, 30)
		rewardLabel.Size = UDim2.new(1, -110, 0, 16)

		local bar = UIKit.ProgressBar(card, { Height = 10 })
		bar.Frame.Position = UDim2.fromOffset(12, 54)
		bar.Frame.Size = UDim2.new(1, -118, 0, 10)
		bar.Set(if claimed then goal else progress, goal, "")

		local progressLabel = UIKit.Text(card, `{math.min(progress, goal)}/{goal}`, "Small", Theme.Colors.Muted)
		progressLabel.Position = UDim2.fromOffset(12, 66)
		progressLabel.Size = UDim2.new(1, -118, 0, 14)

		local button = UIKit.Button(card, {
			Name = "Claim",
			Text = "Claim",
			Variant = "Success",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(86, 54),
			OnClick = onClaim,
		})
		if claimed then
			button.Text = "Done"
			UIKit.SetEnabled(button, false, "Already claimed")
		elseif progress < goal then
			button.Text = `{progress}/{goal}`
			UIKit.SetEnabled(button, false, `Not finished yet ({progress}/{goal})`)
		end
	end

	local function storyClaimable(): boolean
		local story = state and state.Story
		return story ~= nil and not story.Done and story.Progress >= story.Goal
	end

	local function weeklyClaimable(): boolean
		for _, quest in (state and state.Weekly) or {} do
			if not quest.Claimed and quest.Progress >= quest.Goal then
				return true
			end
		end
		return false
	end

	function rebuild()
		for _, child in scroll:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		weeklyHeader = nil
		if not state then
			return
		end
		tabs.SetBadge("story", storyClaimable())
		tabs.SetBadge("weekly", weeklyClaimable())
		local order = 0

		if activeTab == "story" then
			order += 1
			local story = state.Story
			addHeader(order, `Story  -  step {math.min(story.Step, story.Total)}/{story.Total}`, Theme.Colors.Secondary)
			order += 1
			if story.Done then
				addNote(order, "All story missions complete. Great job!", Theme.Colors.Success)
			else
				addCard(order, story.Title, story.Progress, story.Goal, story.Coins, story.Gems, false, function()
					claimRemote:FireServer("S")
				end)
				if story.NextTitle then
					order += 1
					addNote(order, `Next: {story.NextTitle}`)
				end
			end
		else
			order += 1
			weeklyHeader = addHeader(order, "", Theme.Colors.Accent)
			local claimedCount = 0
			for i, quest in state.Weekly do
				order += 1
				if quest.Claimed then
					claimedCount += 1
				end
				addCard(order, quest.Title, quest.Progress, quest.Goal, quest.Coins, quest.Gems, quest.Claimed, function()
					claimRemote:FireServer("W", i)
				end)
			end
			order += 1
			addNote(order, if state.WeeklyBonusClaimed then "Weekly bonus claimed" else `Claim all 3 weekly quests for +{state.WeeklyBonusGems} gems  ({claimedCount}/3)`)
		end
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
		toggle.Text = if count > 0 then `Missions ({count})` else "Missions"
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

	requestRemote:FireServer()
end

return MissionUI
