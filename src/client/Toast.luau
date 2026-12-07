--!nonstrict
-- Toast (change22): server ke Notify messages ko achhe stacked toasts me dikhata hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Sfx = require(script.Parent.Sfx)

local Toast = {}

local MAX_TOASTS = 4
local SHOW_SECONDS = 3

-- Pehle "bura" check hota hai, phir "achha"
local BAD_WORDS = { "need", "not enough", "already", "can't", "cannot", "too fast", "full", "max level", "no room" }
local GOOD_WORDS = { "upgraded", "unlock", "reward", "welcome", "level", "complete", "claimed", "hatched", "bought", "placed", "+" }

local container = nil
local active = {}

local function classify(text: string): string
	local lower = string.lower(text)
	for _, word in BAD_WORDS do
		if string.find(lower, word, 1, true) then
			return "bad"
		end
	end
	for _, word in GOOD_WORDS do
		if string.find(lower, word, 1, true) then
			return "good"
		end
	end
	return "info"
end

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
end

local function remove(item)
	local index = table.find(active, item)
	if index then
		table.remove(active, index)
	end
	if item.Parent then
		local tween = TweenService:Create(item, TweenInfo.new(0.3), { GroupTransparency = 1 })
		tween.Completed:Connect(function()
			item:Destroy()
		end)
		tween:Play()
	end
end

-- kind: "success" | "warning" | "error" | "info" (nahi diya to text se andaza lagta hai: purana tareeka)
function Toast.Show(text: string, forced: string?)
	if not container then
		return
	end
	local kind = if forced == "success" then "good" elseif forced == "error" then "bad" elseif forced == "warning" then "warn" elseif forced == "info" then "info" else classify(text)
	local color = if kind == "bad" then Theme.Colors.Error elseif kind == "good" then Theme.Colors.Success elseif kind == "warn" then Theme.Colors.Warning else Theme.Colors.Info
	local icon = if kind == "bad" then "x" elseif kind == "good" then "+" elseif kind == "warn" then "!" else "i"

	if kind == "bad" then
		Sfx.Play("Error")
	elseif kind == "good" then
		Sfx.Play("Reward")
	elseif kind == "warn" then
		Sfx.Play("Disabled")
	end

	local item = Instance.new("CanvasGroup")
	item.Size = UDim2.new(1, 0, 0, 0)
	item.AutomaticSize = Enum.AutomaticSize.Y
	item.BackgroundColor3 = Theme.Colors.Panel
	item.BackgroundTransparency = 0.05
	item.GroupTransparency = 1
	item.LayoutOrder = os.clock() * 1000
	item.Parent = container
	corner(item, 10)

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 6, 1, 0)
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	bar.Parent = item

	local badge = Instance.new("TextLabel") -- icon: gol rang ka nishan
	badge.Name = "Icon"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 14, 0.5, 0)
	badge.Size = UDim2.fromOffset(22, 22)
	badge.BackgroundColor3 = color
	badge.Text = icon
	badge.Font = Theme.Font.Black
	badge.TextSize = 14
	badge.TextColor3 = Theme.Colors.OnBright
	badge.Parent = item
	corner(badge, Theme.Radii.Pill)

	local pop = Instance.new("UIScale") -- slide / pop-in
	pop.Scale = 0.9
	pop.Parent = item

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Font = Theme.Font.Bold
	label.TextSize = 16
	label.TextColor3 = Theme.Colors.Text
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Parent = item

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 44)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 9)
	padding.PaddingBottom = UDim.new(0, 9)
	padding.Parent = label

	table.insert(active, item)
	while #active > MAX_TOASTS do
		remove(active[1])
	end

	TweenService:Create(item, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
	TweenService:Create(pop, TweenInfo.new(Theme.Anim.Normal, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(SHOW_SECONDS, function()
		if table.find(active, item) then
			remove(item)
		end
	end)
end

-- change8: seedhe style ke saath
function Toast.Success(text: string)
	Toast.Show(text, "success")
end
function Toast.Warning(text: string)
	Toast.Show(text, "warning")
end
function Toast.Error(text: string)
	Toast.Show(text, "error")
end
function Toast.Info(text: string)
	Toast.Show(text, "info")
end

function Toast.Init()
	local player = Players.LocalPlayer
	local notifyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullToast"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	container = Instance.new("Frame")
	container.AnchorPoint = Vector2.new(0.5, 0)
	container.Position = UDim2.new(0.5, 0, 0, 16)
	container.Size = UDim2.fromOffset(420, 0)
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.BackgroundTransparency = 1
	container.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = container

	local camera = workspace.CurrentCamera
	local function fit()
		container.Size = UDim2.fromOffset(math.min(420, camera.ViewportSize.X - 24), 0)
	end
	fit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	notifyRemote.OnClientEvent:Connect(function(text)
		Toast.Show(tostring(text))
	end)
end

return Toast