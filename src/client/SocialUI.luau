--!nonstrict
-- SocialUI: "Visit" button + list of players in the server with Visit and Like buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SocialUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local PINK = Color3.fromRGB(255, 120, 150)
local GREY = Color3.fromRGB(90, 90, 100)
local CARD = Color3.fromRGB(32, 34, 44)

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

local function button(parent: Instance, text: string, color: Color3, size: number?)
	local b = Instance.new("TextButton")
	b.Text = text
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = size or 14
	b.TextColor3 = Color3.fromRGB(20, 20, 20)
	b.Parent = parent
	corner(b, 8)
	return b
end

function SocialUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SocialState")
	local requestRemote = remotes:WaitForChild("SocialRequest")
	local visitRemote = remotes:WaitForChild("SocialVisit")
	local likeRemote = remotes:WaitForChild("SocialLike")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSocial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = button(gui, "Visit", Color3.fromRGB(110, 210, 200))
	toggle.Position = UDim2.fromOffset(16, 230)
	toggle.Size = UDim2.fromOffset(110, 40)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 400)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local baseScale = 1
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		baseScale = math.clamp(math.min(view.X / 480, view.Y / 440), 0.5, 1)
		scale.Scale = baseScale
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "Visit Houses", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(240, 30)

	local mine = label(panel, "", 14, PINK)
	mine.Position = UDim2.fromOffset(16, 40)
	mine.Size = UDim2.fromOffset(240, 18)

	local home = button(panel, "Go Home", GREEN, 13)
	home.AnchorPoint = Vector2.new(1, 0)
	home.Position = UDim2.new(1, -54, 0, 14)
	home.Size = UDim2.fromOffset(90, 30)
	home.Activated:Connect(function()
		visitRemote:FireServer(0)
	end)

	local close = button(panel, "X", Color3.fromRGB(70, 70, 82), 16)
	close.TextColor3 = Color3.new(1, 1, 1)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(10, 68)
	list.Size = UDim2.new(1, -20, 1, -78)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local empty = label(list, "No other players here yet. Invite a friend!", 14, Color3.fromRGB(190, 190, 200), Enum.Font.Gotham)
	empty.Size = UDim2.new(1, 0, 0, 40)
	empty.TextWrapped = true
	empty.Visible = false

	local function render(state)
		mine.Text = `Your house: {state.MyLikes} likes`
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		empty.Visible = #state.Players == 0
		for i, info in state.Players do
			local row = Instance.new("Frame")
			row.LayoutOrder = i
			row.Size = UDim2.new(1, -8, 0, 58)
			row.BackgroundColor3 = CARD
			row.Parent = list
			corner(row, 10)

			local name = label(row, info.Name, 15, Color3.new(1, 1, 1))
			name.Position = UDim2.fromOffset(12, 8)
			name.Size = UDim2.new(1, -190, 0, 20)
			name.TextTruncate = Enum.TextTruncate.AtEnd

			local sub = label(row, `{info.House}  -  {info.Likes} likes`, 12, Color3.fromRGB(190, 190, 200), Enum.Font.Gotham)
			sub.Position = UDim2.fromOffset(12, 30)
			sub.Size = UDim2.new(1, -190, 0, 18)
			sub.TextTruncate = Enum.TextTruncate.AtEnd

			local like = button(row, if info.Liked then "Liked" else "Like", if info.Liked then GREY else PINK, 13)
			like.AnchorPoint = Vector2.new(1, 0.5)
			like.Position = UDim2.new(1, -10, 0.5, 0)
			like.Size = UDim2.fromOffset(70, 36)
			like.Active = not info.Liked
			like.Activated:Connect(function()
				likeRemote:FireServer(info.UserId)
			end)

			local visit = button(row, "Visit", GOLD, 13)
			visit.AnchorPoint = Vector2.new(1, 0.5)
			visit.Position = UDim2.new(1, -86, 0.5, 0)
			visit.Size = UDim2.fromOffset(70, 36)
			visit.Activated:Connect(function()
				visitRemote:FireServer(info.UserId)
			end)
		end
	end

	stateRemote.OnClientEvent:Connect(render)

	local open = false
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		open = panel.Visible
	end)
	local function setOpen(value: boolean)
		open = value
		panel.Visible = value
		if value then
			requestRemote:FireServer()
			scale.Scale = baseScale * 0.85
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
			-- keep the list fresh while the menu is open (players join / leave)
			task.spawn(function()
				while open and gui.Parent do
					task.wait(6)
					if open then
						requestRemote:FireServer()
					end
				end
			end)
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
end

return SocialUI