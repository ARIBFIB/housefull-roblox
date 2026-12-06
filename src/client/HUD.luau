--!nonstrict
-- HUD: spinning coins, floating "+N" popups, welcome message.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HUD = {}

function HUD.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local collected = remotes:WaitForChild("CoinCollected")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Spin + bob every tagged coin (visual only, done locally)
	local coins = {} -- [part] = base position
	local function addCoin(part)
		if part:IsA("BasePart") then
			coins[part] = part.Position
		end
	end
	for _, part in CollectionService:GetTagged("SpinCoin") do
		addCoin(part)
	end
	CollectionService:GetInstanceAddedSignal("SpinCoin"):Connect(addCoin)
	CollectionService:GetInstanceRemovedSignal("SpinCoin"):Connect(function(part)
		coins[part] = nil
	end)

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for part, base in coins do
			if part.Parent then
				local bob = math.sin(t * 2 + base.X) * 0.4
				part.CFrame = CFrame.new(base + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * 3, 0)
			end
		end
	end)

	-- Floating "+N" where the coin was collected
	collected.OnClientEvent:Connect(function(amount, position)
		local camera = workspace.CurrentCamera
		local screen, onScreen = camera:WorldToViewportPoint(position)
		local start = if onScreen then UDim2.fromOffset(screen.X, screen.Y) else UDim2.fromScale(0.5, 0.5)

		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = start
		label.Size = UDim2.fromOffset(100, 40)
		label.Font = Enum.Font.GothamBlack
		label.TextSize = 28
		label.TextColor3 = Color3.fromRGB(255, 210, 60)
		label.TextStrokeTransparency = 0.4
		label.Text = `+{amount}`
		label.Parent = gui

		local tween = TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = start - UDim2.fromOffset(0, 70),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		})
		tween.Completed:Connect(function()
			label:Destroy()
		end)
		tween:Play()
	end)

	-- Welcome banner
	local banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 80)
	banner.Size = UDim2.fromOffset(520, 40)
	banner.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	banner.BackgroundTransparency = 0.25
	banner.TextColor3 = Color3.new(1, 1, 1)
	banner.Font = Enum.Font.GothamBold
	banner.TextSize = 16
	banner.Text = "Welcome to Housefull! Collect gold coins, then press B to shop for your house."
	banner.TextWrapped = true
	banner.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = banner

	task.delay(7, function()
		local fade = TweenService:Create(banner, TweenInfo.new(0.6), { BackgroundTransparency = 1, TextTransparency = 1 })
		fade.Completed:Connect(function()
			banner:Destroy()
		end)
		fade:Play()
	end)
end

return HUD