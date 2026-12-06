--!nonstrict
-- TutorialUI: a small guide card at the top of the screen. Shows the current step and progress.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local TutorialUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)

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

function TutorialUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("TutorialState")
	local skipRemote = remotes:WaitForChild("TutorialSkip")
	local requestRemote = remotes:WaitForChild("TutorialRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullTutorial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, 128)
	card.Size = UDim2.fromOffset(380, 76)
	card.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	card.BackgroundTransparency = 0.1
	card.Visible = false
	card.Parent = gui
	corner(card, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = card

	local scale = Instance.new("UIScale")
	scale.Parent = card
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(view.X / 440, 0.6, 1)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local stepLabel = label(card, "", 12, GOLD)
	stepLabel.Position = UDim2.fromOffset(12, 6)
	stepLabel.Size = UDim2.fromOffset(200, 16)

	local textLabel = label(card, "", 15, Color3.new(1, 1, 1))
	textLabel.Position = UDim2.fromOffset(12, 22)
	textLabel.Size = UDim2.new(1, -24, 0, 22)
	textLabel.TextWrapped = true
	textLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.fromOffset(12, 52)
	barBack.Size = UDim2.new(1, -110, 0, 12)
	barBack.BackgroundColor3 = Color3.fromRGB(55, 58, 72)
	barBack.Parent = card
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

	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -10, 1, -8)
	skip.Size = UDim2.fromOffset(80, 22)
	skip.BackgroundColor3 = Color3.fromRGB(70, 70, 82)
	skip.Text = "Skip"
	skip.Font = Enum.Font.GothamBold
	skip.TextSize = 12
	skip.TextColor3 = Color3.new(1, 1, 1)
	skip.Parent = card
	corner(skip, 6)
	skip.Activated:Connect(function()
		skipRemote:FireServer()
	end)

	local lastStep = 0
	stateRemote.OnClientEvent:Connect(function(state)
		if state.Done then
			card.Visible = false
			return
		end
		card.Visible = true
		stepLabel.Text = `GETTING STARTED  {state.Step}/{state.Total}`
		textLabel.Text = state.Text
		count.Text = `{state.Progress} / {state.Goal}`
		TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(state.Progress / state.Goal, 0, 1), 1) }):Play()

		if state.Step ~= lastStep then
			lastStep = state.Step
			-- small pop so kids notice the new goal
			scale.Scale = scale.Scale * 1.08
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 440, 0.6, 1),
			}):Play()
		end
	end)

	requestRemote:FireServer()
end

return TutorialUI