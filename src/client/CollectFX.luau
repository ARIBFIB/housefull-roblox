--!nonstrict
-- CollectFX (change22): coin uthane par sparks + sound + combo. HUD ka "+N" popup waisa hi rehta hai.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Sfx = require(script.Parent.Sfx)

local CollectFX = {}

local COMBO_WINDOW = 1.5
local SPARKS = 6
local rng = Random.new()

function CollectFX.Init()
	local player = Players.LocalPlayer
	local collected = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CoinCollected")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullFX"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 8
	gui.Parent = player:WaitForChild("PlayerGui")

	local comboLabel = Instance.new("TextLabel")
	comboLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	comboLabel.Position = UDim2.fromScale(0.5, 0.3)
	comboLabel.Size = UDim2.fromOffset(240, 44)
	comboLabel.BackgroundTransparency = 1
	comboLabel.Font = Theme.Font.Black
	comboLabel.TextSize = 30
	comboLabel.TextColor3 = Theme.Colors.Accent
	comboLabel.TextStrokeTransparency = 0.3
	comboLabel.TextTransparency = 1
	comboLabel.TextStrokeTransparency = 1
	comboLabel.Parent = gui

	local combo = 0
	local lastTime = 0
	local comboToken = 0

	collected.OnClientEvent:Connect(function(_amount, position)
		-- Combo
		local now = os.clock()
		if now - lastTime <= COMBO_WINDOW then
			combo += 1
		else
			combo = 1
		end
		lastTime = now

		Sfx.Play("Coin", math.min(combo - 1, 8) * 0.08)

		if combo >= 3 then
			comboToken += 1
			local mine = comboToken
			comboLabel.Text = `Combo x{combo}!`
			comboLabel.TextTransparency = 0
			comboLabel.TextStrokeTransparency = 0.3
			task.delay(1.2, function()
				if comboToken == mine then
					TweenService:Create(comboLabel, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				end
			end)
		end

		-- Sparks
		local camera = workspace.CurrentCamera
		if typeof(position) ~= "Vector3" then
			return
		end
		local screen, onScreen = camera:WorldToViewportPoint(position)
		if not onScreen then
			return
		end
		local start = UDim2.fromOffset(screen.X, screen.Y)
		for i = 1, SPARKS do
			local dot = Instance.new("Frame")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = start
			dot.Size = UDim2.fromOffset(10, 10)
			dot.BackgroundColor3 = Color3.fromRGB(255, 210, 60)
			dot.BorderSizePixel = 0
			dot.Parent = gui
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = dot

			local angle = (i / SPARKS) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local distance = rng:NextNumber(35, 70)
			TweenService:Create(dot, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = start + UDim2.fromOffset(math.cos(angle) * distance, math.sin(angle) * distance - 20),
				Size = UDim2.fromOffset(3, 3),
				BackgroundTransparency = 1,
			}):Play()
			Debris:AddItem(dot, 0.6)
		end
	end)
end

return CollectFX