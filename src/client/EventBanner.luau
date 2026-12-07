--!nonstrict
-- EventBanner (change32): active events ki chhoti patti (top-left). Sirf dikhawa; bonus server lagata hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Events = require(ReplicatedStorage.Shared.Events)

local EventBanner = {}

local function formatLeft(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 86400 then
		return string.format("%dd %02dh", seconds // 86400, (seconds % 86400) // 3600)
	end
	return string.format("%dh %02dm", seconds // 3600, (seconds % 3600) // 60)
end

function EventBanner.Init()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullEvents"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	local container = Instance.new("Frame")
	container.Position = UDim2.fromOffset(110, 8)
	container.Size = UDim2.fromOffset(380, 0)
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.BackgroundTransparency = 1
	container.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	local pills = {}
	for order, id in Events.Order do
		local def = Events.List[id]

		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, 0, 0, 28)
		frame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
		frame.BackgroundTransparency = 0.1
		frame.LayoutOrder = order
		frame.Visible = false
		frame.Parent = container
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = frame

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 5, 1, 0)
		bar.BackgroundColor3 = def.Color
		bar.BorderSizePixel = 0
		bar.Parent = frame
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 8)
		bc.Parent = bar

		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromOffset(14, 0)
		text.Size = UDim2.new(1, -20, 1, 0)
		text.Font = Enum.Font.GothamBold
		text.TextSize = 12
		text.TextColor3 = Color3.new(1, 1, 1)
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextTruncate = Enum.TextTruncate.AtEnd
		text.Text = ""
		text.Parent = frame

		pills[id] = { Frame = frame, Text = text, Def = def }
	end

	task.spawn(function()
		while true do
			local now = math.floor(workspace:GetServerTimeNow())
			for id, pill in pills do
				local active = Events.IsActive(id, now)
				pill.Frame.Visible = active
				if active then
					pill.Text.Text = `{pill.Def.Name}: {pill.Def.Desc}  ({formatLeft(Events.SecondsLeft(id, now))} left)`
				end
			end
			task.wait(1)
		end
	end)
end

return EventBanner