--!nonstrict
-- JobsUI: shows the current job (objective, timer, cancel button) and glowing beacons at targets.
-- Everything here is visual. The server decides when a job is completed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JobsUI = {}

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function makeLabel(parent: Instance, size: number, font: Enum.Font, color: Color3)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.TextSize = size
	label.Font = font
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Text = ""
	label.Parent = parent
	return label
end

function JobsUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local updateRemote = remotes:WaitForChild("JobUpdate")
	local cancelRemote = remotes:WaitForChild("CancelJob")

	local gui = Instance.new("ScreenGui")
	gui.Name = "JobsUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Visible = false
	panel.Position = UDim2.new(0, 16, 0.3, 0)
	panel.Size = UDim2.fromOffset(270, 132)
	panel.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	panel.BackgroundTransparency = 0.15
	panel.Parent = gui
	corner(panel, 10)

	local title = makeLabel(panel, 20, Enum.Font.GothamBlack, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(12, 8)
	title.Size = UDim2.new(1, -24, 0, 26)

	local objective = makeLabel(panel, 14, Enum.Font.Gotham, Color3.fromRGB(215, 218, 230))
	objective.Position = UDim2.fromOffset(12, 36)
	objective.Size = UDim2.new(1, -24, 0, 40)

	local timer = makeLabel(panel, 18, Enum.Font.GothamBold, Color3.fromRGB(255, 210, 80))
	timer.Position = UDim2.fromOffset(12, 82)
	timer.Size = UDim2.new(0.5, 0, 0, 28)

	local cancel = Instance.new("TextButton")
	cancel.Text = "Cancel job"
	cancel.Font = Enum.Font.GothamBold
	cancel.TextSize = 13
	cancel.TextColor3 = Color3.fromRGB(20, 20, 20)
	cancel.BackgroundColor3 = Color3.fromRGB(235, 120, 120)
	cancel.AnchorPoint = Vector2.new(1, 1)
	cancel.Position = UDim2.new(1, -10, 1, -10)
	cancel.Size = UDim2.fromOffset(96, 28)
	cancel.Parent = panel
	corner(cancel, 6)
	cancel.Activated:Connect(function()
		cancelRemote:FireServer()
	end)

	-- Local-only beacons
	local markers = Instance.new("Folder")
	markers.Name = "JobMarkers"
	markers.Parent = workspace

	local current = nil
	local distanceLabels = {} -- { Label, Position }

	local function localPart(size: Vector3, position: Vector3, color: Color3, transparency: number)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Transparency = transparency
		part.Size = size
		part.Position = position
		part.Parent = markers
		return part
	end

	local function render(state)
		markers:ClearAllChildren()
		table.clear(distanceLabels)
		current = state
		if not state then
			panel.Visible = false
			return
		end

		panel.Visible = true
		title.Text = state.Title
		title.TextColor3 = state.Color
		objective.Text = state.Objective

		for _, target in state.Targets do
			localPart(Vector3.new(1.4, 60, 1.4), target.Position + Vector3.new(0, 30, 0), state.Color, 0.55)
			local gem = localPart(Vector3.new(3, 3, 3), target.Position + Vector3.new(0, 4, 0), state.Color, 0.1)
			gem.Shape = Enum.PartType.Ball

			if state.ShowDistance then
				local billboard = Instance.new("BillboardGui")
				billboard.Size = UDim2.fromOffset(120, 30)
				billboard.StudsOffset = Vector3.new(0, 3, 0)
				billboard.AlwaysOnTop = true
				billboard.Adornee = gem
				billboard.Parent = gem
				local label = Instance.new("TextLabel")
				label.BackgroundTransparency = 1
				label.Size = UDim2.fromScale(1, 1)
				label.Font = Enum.Font.GothamBold
				label.TextSize = 18
				label.TextColor3 = Color3.new(1, 1, 1)
				label.TextStrokeTransparency = 0.3
				label.Text = ""
				label.Parent = billboard
				table.insert(distanceLabels, { Label = label, Position = target.Position })
			end
		end
	end

	updateRemote.OnClientEvent:Connect(render)

	RunService.Heartbeat:Connect(function()
		if not current then
			return
		end
		local remaining = math.max(0, current.EndsAt - workspace:GetServerTimeNow())
		timer.Text = `Time: {math.ceil(remaining)}s`

		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			for _, entry in distanceLabels do
				local flat = Vector3.new(root.Position.X - entry.Position.X, 0, root.Position.Z - entry.Position.Z)
				entry.Label.Text = `{math.floor(flat.Magnitude)} studs`
			end
		end
	end)
end

return JobsUI