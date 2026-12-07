--!nonstrict
-- SpinUI (change31): "Daily Spin" button + panel. Inaam server deta hai; yahan sirf animation aur text.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spin = require(ReplicatedStorage.Shared.Spin)

local SpinUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local ROW = Color3.fromRGB(42, 45, 56)
local ROW_HI = Color3.fromRGB(255, 190, 50)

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

function SpinUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SpinState")
	local resultRemote = remotes:WaitForChild("SpinResult")
	local requestRemote = remotes:WaitForChild("SpinRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSpin"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Pehla TextButton = menu bar ka toggle (MenuBar ise utha leta hai)
	local toggle = Instance.new("TextButton")
	toggle.Name = "SpinToggle"
	toggle.Size = UDim2.fromOffset(120, 40)
	toggle.BackgroundColor3 = Color3.fromRGB(180, 120, 255)
	toggle.Text = "Daily Spin"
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
	panel.Name = "SpinPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(400, 420)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Daily Spin", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 30)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(30, 30)
	close.BackgroundColor3 = Color3.fromRGB(70, 72, 84)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 16
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = panel
	corner(close, 8)

	local list = Instance.new("Frame")
	list.Position = UDim2.fromOffset(16, 50)
	list.Size = UDim2.new(1, -32, 0, #Spin.Prizes * 30)
	list.BackgroundTransparency = 1
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list

	local rows = {}
	for i, prize in Spin.Prizes do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 26)
		row.BackgroundColor3 = ROW
		row.LayoutOrder = i
		row.Parent = list
		corner(row, 6)

		local name = label(row, prize.Name, 14, Color3.new(1, 1, 1))
		name.Position = UDim2.fromOffset(10, 0)
		name.Size = UDim2.new(0.6, 0, 1, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left

		local odds = label(row, `{Spin.Percent(prize)}%`, 13, Color3.fromRGB(170, 175, 190), Enum.Font.Gotham)
		odds.AnchorPoint = Vector2.new(1, 0)
		odds.Position = UDim2.new(1, -10, 0, 0)
		odds.Size = UDim2.new(0.3, 0, 1, 0)
		odds.TextXAlignment = Enum.TextXAlignment.Right

		rows[i] = { Frame = row, Name = name }
	end

	local resultLabel = label(panel, "", 18, GOLD)
	resultLabel.Position = UDim2.new(0, 16, 0, 50 + #Spin.Prizes * 30 + 6)
	resultLabel.Size = UDim2.new(1, -32, 0, 26)

	local spinButton = Instance.new("TextButton")
	spinButton.AnchorPoint = Vector2.new(0.5, 1)
	spinButton.Position = UDim2.new(0.5, 0, 1, -42)
	spinButton.Size = UDim2.fromOffset(260, 44)
	spinButton.BackgroundColor3 = GREEN
	spinButton.Font = Enum.Font.GothamBold
	spinButton.TextSize = 18
	spinButton.TextColor3 = Color3.fromRGB(20, 20, 20)
	spinButton.Text = "Spin!"
	spinButton.Parent = panel
	corner(spinButton, 10)

	local footer = label(panel, "Odds are shown above. Spins reset every day.", 12, Color3.fromRGB(170, 175, 190), Enum.Font.Gotham)
	footer.AnchorPoint = Vector2.new(0.5, 1)
	footer.Position = UDim2.new(0.5, 0, 1, -12)
	footer.Size = UDim2.new(1, -32, 0, 22)

	local state = nil
	local endClock = 0
	local spinning = false
	local requested = 0

	local function highlight(index: number?)
		for i, r in rows do
			r.Frame.BackgroundColor3 = if i == index then ROW_HI else ROW
			r.Name.TextColor3 = if i == index then Color3.fromRGB(20, 20, 20) else Color3.new(1, 1, 1)
		end
	end

	local function refresh()
		if not state then
			return
		end
		dot.Visible = state.CanFree
		if spinning then
			return
		end
		if state.CanFree then
			spinButton.Text = "Free spin!"
			spinButton.BackgroundColor3 = GREEN
		elseif state.PaidLeft > 0 then
			spinButton.Text = `Spin for {state.GemCost} gems ({state.PaidLeft} left)`
			spinButton.BackgroundColor3 = GOLD
		else
			spinButton.Text = `Next free spin in {formatTime(endClock - os.clock())}`
			spinButton.BackgroundColor3 = GREY
		end
	end

	local function animate(index: number)
		spinning = true
		spinButton.Text = "Spinning..."
		spinButton.BackgroundColor3 = GREY
		resultLabel.Text = ""
		local n = #rows
		local steps = n * 3 + index
		local current = 0
		for step = 1, steps do
			current = (current % n) + 1
			highlight(current)
			task.wait(0.05 + 0.18 * (step / steps) ^ 3)
		end
		highlight(index)
		resultLabel.Text = `You won: {Spin.Prizes[index].Name}!`
		spinning = false
		refresh()
	end

	stateRemote.OnClientEvent:Connect(function(s)
		state = s
		endClock = os.clock() + (s.SecondsLeft or 0)
		refresh()
	end)

	resultRemote.OnClientEvent:Connect(function(index)
		if type(index) == "number" and Spin.Prizes[index] and not spinning then
			task.spawn(animate, index)
		end
	end)

	spinButton.Activated:Connect(function()
		if spinning or not state then
			return
		end
		if state.CanFree or state.PaidLeft > 0 then
			requestRemote:FireServer("Spin") -- server na kare to (gems kam) Toast batata hai
		end
	end)

	-- Har second countdown; din badalne par naya state mango
	task.spawn(function()
		while true do
			task.wait(1)
			refresh()
			if state and endClock - os.clock() <= 0 and os.clock() - requested > 5 then
				requested = os.clock()
				requestRemote:FireServer("State")
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	requestRemote:FireServer("State")
end

return SpinUI