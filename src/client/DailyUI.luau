--!nonstrict
-- DailyUI: "Daily Reward" button (bottom row) + a 7-day panel with a claim button and countdown.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Daily = require(ReplicatedStorage.Shared.Daily)

local DailyUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local DARK = Color3.fromRGB(32, 34, 44)
local DONE = Color3.fromRGB(40, 90, 60)
local GREY = Color3.fromRGB(90, 90, 100)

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
	l.Parent = parent
	return l
end

local function formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
end

function DailyUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("DailyState")
	local claimRemote = remotes:WaitForChild("DailyClaim")
	local requestRemote = remotes:WaitForChild("DailyRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullDaily"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Bottom-row button (next to Shop / Store / Progress)
	local toggle = Instance.new("TextButton")
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 430, 1, -16)
	toggle.Size = UDim2.fromOffset(130, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(255, 120, 150)
	toggle.Text = "Daily Reward"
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

	-- Panel
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(480, 290)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local baseScale = 1
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		baseScale = math.clamp(math.min(view.X / 520, view.Y / 330), 0.5, 1)
		scale.Scale = baseScale
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "Daily Reward", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(300, 30)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local streakLabel = label(panel, "", 14, GOLD)
	streakLabel.Position = UDim2.fromOffset(16, 40)
	streakLabel.Size = UDim2.fromOffset(300, 20)
	streakLabel.TextXAlignment = Enum.TextXAlignment.Left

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

	-- 7 day tiles
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(12, 76)
	row.Size = UDim2.new(1, -24, 0, 112)
	row.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	local tiles = {}
	for i, reward in Daily.Rewards do
		local tile = Instance.new("Frame")
		tile.LayoutOrder = i
		tile.Size = UDim2.fromOffset(60, 112)
		tile.BackgroundColor3 = DARK
		tile.Parent = row
		corner(tile, 8)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = DARK
		stroke.Parent = tile

		local day = label(tile, `Day {i}`, 13, Color3.new(1, 1, 1))
		day.Position = UDim2.fromOffset(0, 6)
		day.Size = UDim2.new(1, 0, 0, 18)

		local coins = label(tile, `{reward.Coins}`, 20, GOLD, Enum.Font.GothamBlack)
		coins.Position = UDim2.fromOffset(0, 28)
		coins.Size = UDim2.new(1, 0, 0, 24)
		local coinsTag = label(tile, "coins", 11, Color3.fromRGB(200, 200, 210), Enum.Font.Gotham)
		coinsTag.Position = UDim2.fromOffset(0, 50)
		coinsTag.Size = UDim2.new(1, 0, 0, 14)

		local gems = label(tile, if reward.Gems then `+{reward.Gems} gems` else "", 12, Color3.fromRGB(120, 210, 255))
		gems.Position = UDim2.fromOffset(0, 68)
		gems.Size = UDim2.new(1, 0, 0, 16)

		local status = label(tile, "", 11, Color3.new(1, 1, 1))
		status.Position = UDim2.new(0, 0, 1, -22)
		status.Size = UDim2.new(1, 0, 0, 16)

		tiles[i] = { Frame = tile, Stroke = stroke, Status = status }
	end

	local claim = Instance.new("TextButton")
	claim.AnchorPoint = Vector2.new(0.5, 1)
	claim.Position = UDim2.new(0.5, 0, 1, -18)
	claim.Size = UDim2.fromOffset(260, 46)
	claim.BackgroundColor3 = GREEN
	claim.Text = "Claim reward"
	claim.Font = Enum.Font.GothamBlack
	claim.TextSize = 18
	claim.TextColor3 = Color3.fromRGB(15, 30, 20)
	claim.Parent = panel
	corner(claim, 10)

	-- State
	local state = nil
	local deadline = 0 -- os.clock() when the next reward unlocks
	local waiting = false

	local function render()
		if not state then
			return
		end
		for i, tile in tiles do
			local done, current
			if state.CanClaim then
				done = i < state.Position
				current = i == state.Position
			else
				done = i <= state.Position
				current = false
			end
			tile.Frame.BackgroundColor3 = if current then Color3.fromRGB(70, 56, 20) elseif done then DONE else DARK
			tile.Stroke.Color = if current then GOLD else tile.Frame.BackgroundColor3
			tile.Status.Text = if current then "Today!" elseif done then "Claimed" else ""
		end
		streakLabel.Text = if state.Streak == 1 then "Streak: 1 day" else `Streak: {state.Streak} days`
		dot.Visible = state.CanClaim
		if state.CanClaim then
			claim.Active = not waiting
			claim.BackgroundColor3 = if waiting then GREY else GREEN
			claim.Text = if waiting then "..." else "Claim reward"
		else
			claim.Active = false
			claim.BackgroundColor3 = GREY
			claim.Text = `Next reward in {formatTime(deadline - os.clock())}`
		end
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

	local firstState = true
	stateRemote.OnClientEvent:Connect(function(data)
		state = data
		waiting = false
		deadline = os.clock() + data.SecondsLeft
		render()
		if firstState then
			firstState = false
			if data.CanClaim then
				task.delay(3, function()
					setOpen(true) -- greet returning players with their reward
				end)
			end
		end
	end)

	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	claim.Activated:Connect(function()
		if state and state.CanClaim and not waiting then
			waiting = true
			render()
			claimRemote:FireServer()
			task.delay(4, function()
				if waiting then
					waiting = false -- no answer: let the player try again
					render()
				end
			end)
		end
	end)

	-- Countdown; when the timer ends, ask the server whether a new day started
	task.spawn(function()
		while gui.Parent do
			task.wait(0.5)
			if state and not state.CanClaim then
				if os.clock() >= deadline then
					deadline = os.clock() + 5
					requestRemote:FireServer()
				end
				render()
			end
		end
	end)

	requestRemote:FireServer() -- in case the server pushed before this script was listening
end

return DailyUI