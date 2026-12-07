--!nonstrict
-- MenuBar (change18): ek hi bar me saare menu buttons + "ek waqt me ek panel" rule.
-- Purani UIs apne toggle buttons khud banati hain; yahan hum unhe ek layout me le aate hain.

local Players = game:GetService("Players")

local MenuBar = {}

-- Order = bar ka order. panel = us UI ke panel ka naam (nahi diya to pehla Frame).
local ITEMS = {
	{ gui = "HousefullUI", panel = "ShopPanel" },
	{ gui = "HousefullStore", panel = "StorePanel" },
	{ gui = "HousefullProgress", panel = "ProgressPanel" },
	{ gui = "HousefullUpgrades" },
	{ gui = "HousefullEquipment", panel = "EquipPanel" },
	{ gui = "HousefullDaily" },
	{ gui = "HousefullSpin", panel = "SpinPanel" },
	{ gui = "HousefullDecor", panel = "DecorPanel" },
	{ gui = "HousefullTitles", panel = "TitlesPanel" },
	{ gui = "HousefullFusion", panel = "FusionPanel" },
	{ gui = "HousefullLevel", panel = "LevelPanel" },
	{ gui = "HousefullSkills", panel = "SkillPanel" },
	{ gui = "HousefullQuests" },
	{ gui = "HousefullMissions", panel = "MissionPanel" },
	{ gui = "HousefullAchievements" },
	{ gui = "HousefullPets" },
	{ gui = "HousefullSocial" },
	{ gui = "HousefullWorld", panel = "WorldPanel" },
	{ gui = "HousefullFacilities", panel = "FacilityPanel" },
	{ gui = "HousefullBank", panel = "BankPanel" },
	{ gui = "HousefullSettings"},
}

-- More menu (change6): ye buttons bar me nahi, "More" popup me rehte hain. Bar me rakhna ho to line hata do.
local MORE = {
	HousefullDaily = true,
	HousefullSpin = true,
	HousefullQuests = true,
	HousefullDecor = true,
	HousefullTitles = true,
	HousefullFusion = true,
	HousefullAchievements = true,
	HousefullPets = true,
	HousefullSocial = true,
	HousefullWorld = true,
	HousefullFacilities = true,
	HousefullBank = true,
	HousefullSettings = true,
}

function MenuBar.Init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local camera = workspace.CurrentCamera

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 7
	gui.Parent = playerGui

	local bar = Instance.new("Frame")
	bar.Name = "MenuBar"
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.new(0, 12, 1, -12)
	bar.Size = UDim2.fromOffset(400, 0)
	bar.AutomaticSize = Enum.AutomaticSize.Y
	bar.BackgroundTransparency = 1
	bar.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Wraps = true
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = bar

	local buttons = {}
	local panels = {}

	-- More menu (change6): popup grid + "More" button. Locked (chhupe) buttons popup me nahi dikhte.
	local morePanel = Instance.new("Frame")
	morePanel.Name = "MorePanel"
	morePanel.AnchorPoint = Vector2.new(0, 1)
	morePanel.AutomaticSize = Enum.AutomaticSize.XY
	morePanel.Size = UDim2.fromOffset(0, 0)
	morePanel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	morePanel.Visible = false
	morePanel.Parent = gui

	local moreCorner = Instance.new("UICorner")
	moreCorner.CornerRadius = UDim.new(0, 10)
	moreCorner.Parent = morePanel

	local morePad = Instance.new("UIPadding")
	morePad.PaddingTop = UDim.new(0, 8)
	morePad.PaddingBottom = UDim.new(0, 8)
	morePad.PaddingLeft = UDim.new(0, 8)
	morePad.PaddingRight = UDim.new(0, 8)
	morePad.Parent = morePanel

	local moreGrid = Instance.new("UIGridLayout")
	moreGrid.CellSize = UDim2.fromOffset(104, 38)
	moreGrid.CellPadding = UDim2.fromOffset(6, 6)
	moreGrid.FillDirectionMaxCells = 3
	moreGrid.SortOrder = Enum.SortOrder.LayoutOrder
	moreGrid.Parent = morePanel

	local moreButton = Instance.new("TextButton")
	moreButton.Name = "MoreButton"
	moreButton.Text = "More"
	moreButton.Font = Enum.Font.GothamBold
	moreButton.TextColor3 = Color3.fromRGB(20, 20, 20)
	moreButton.BackgroundColor3 = Color3.fromRGB(200, 205, 215)
	moreButton.TextScaled = true
	moreButton.TextWrapped = true
	moreButton.LayoutOrder = 1000
	moreButton.Visible = false
	moreButton.Parent = bar
	local moreLimit = Instance.new("UITextSizeConstraint")
	moreLimit.MinTextSize = 8
	moreLimit.MaxTextSize = 16
	moreLimit.Parent = moreButton
	local moreButtonCorner = Instance.new("UICorner")
	moreButtonCorner.CornerRadius = UDim.new(0, 8)
	moreButtonCorner.Parent = moreButton
	table.insert(buttons, moreButton)

	-- Popup me koi visible button nahi to More button bhi chhupao
	local function updateMore()
		local count = 0
		for _, child in morePanel:GetChildren() do
			if child:IsA("TextButton") and child.Visible then
				count += 1
			end
		end
		moreButton.Visible = count > 0
		if count == 0 then
			morePanel.Visible = false
		end
	end

	moreButton.Activated:Connect(function()
		if morePanel.Visible then
			morePanel.Visible = false
			return
		end
		morePanel.Position = UDim2.fromOffset(bar.AbsolutePosition.X, bar.AbsolutePosition.Y - 8)
		morePanel.Visible = true
		-- Screen se bahar na jaye (phone)
		task.defer(function()
			local view = camera.ViewportSize
			local size = morePanel.AbsoluteSize
			local x = math.clamp(bar.AbsolutePosition.X, 6, math.max(6, view.X - size.X - 6))
			morePanel.Position = UDim2.fromOffset(x, bar.AbsolutePosition.Y - 8)
		end)
	end)

	-- Jin panels me UIScale nahi hai unhe screen ke hisaab se chhota karo
	local function fitPanel(panel)
		if panel:FindFirstChildOfClass("UIScale") then
			return
		end
		local w, h = panel.Size.X.Offset, panel.Size.Y.Offset
		if w <= 0 or h <= 0 then
			return
		end
		local scale = Instance.new("UIScale")
		scale.Parent = panel
		local function fit()
			local view = camera.ViewportSize
			scale.Scale = math.clamp(math.min((view.X - 24) / w, (view.Y - 130) / h), 0.5, 1)
		end
		fit()
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	for i, item in ITEMS do
		local g = playerGui:WaitForChild(item.gui, 10)
		if g then
			local toggle = g:FindFirstChildOfClass("TextButton")
			local panel = (item.panel and g:FindFirstChild(item.panel)) or g:FindFirstChildWhichIsA("Frame")

			if toggle then
				toggle.AnchorPoint = Vector2.new(0, 0)
				toggle.LayoutOrder = i
				toggle.TextScaled = true
				toggle.TextWrapped = true
				local limit = Instance.new("UITextSizeConstraint")
				limit.MinTextSize = 8
				limit.MaxTextSize = 16
				limit.Parent = toggle
				local inMore = MORE[item.gui] == true
				toggle.Parent = inMore and morePanel or bar
				toggle.Activated:Connect(function()
					morePanel.Visible = false
				end)
				if inMore then
					toggle:GetPropertyChangedSignal("Visible"):Connect(updateMore)
					updateMore()
				end
				table.insert(buttons, toggle)
			end

			if panel then
				if panel.Name == "ShopPanel" then
					panel.AnchorPoint = Vector2.new(0.5, 0.5)
					panel.Position = UDim2.fromScale(0.5, 0.5)
				end
				fitPanel(panel)
				table.insert(panels, panel)
			end
		end
	end

	-- Ek waqt me ek hi panel open
	for _, panel in panels do
		panel:GetPropertyChangedSignal("Visible"):Connect(function()
			if panel.Visible then
				for _, other in panels do
					if other ~= panel and other.Visible then
						other.Visible = false
					end
				end
			end
		end)
	end

	-- Phone / PC ke hisaab se button size aur bar ki width
	local function layoutBar()
		local view = camera.ViewportSize
		local compact = view.X < 700
		local w = compact and 88 or 112
		local h = compact and 36 or 40
		-- bottom-right gems strip (220 + margin) ke liye jagah chhodo
		bar.Size = UDim2.fromOffset(math.max(180, view.X - 12 - 256), 0)
		for _, button in buttons do
			button.Size = UDim2.fromOffset(w, h)
		end
	end
	layoutBar()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutBar)
end

return MenuBar