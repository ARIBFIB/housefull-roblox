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
	{ gui = "HousefullQuests" },
	{ gui = "HousefullAchievements" },
	{ gui = "HousefullPets" },
	{ gui = "HousefullSocial" },
	{ gui = "HousefullWorld", panel = "WorldPanel" },
	{ gui = "HousefullFacilities", panel = "FacilityPanel" },
	{ gui = "HousefullBank", panel = "BankPanel" },
	{ gui = "HousefullSettings"},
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
				toggle.Parent = bar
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