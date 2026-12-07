--!nonstrict
-- LevelUI (change37): chhota "Lv N" chip (top-left) + Player Level panel + level-up banner.
-- Chip par click = panel khulta hai. Menu bar me alag button nahi (screen saaf rahe), lekin panel "ek waqt me ek panel" rule me aata hai.
-- Sab kuch Player attributes (PlayerLevel / PlayerXP / PlayerClaimed) se; inaam server deta hai (LevelClaim remote).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Levels = require(ReplicatedStorage.Shared.Levels)

local LevelUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local PANEL = Color3.fromRGB(24, 26, 34)
local ROW = Color3.fromRGB(42, 45, 56)
local MUTED = Color3.fromRGB(170, 175, 190)

local ROWS = 6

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

local function rewardText(level: number): string
	local reward = Levels.Reward(level)
	local text = `+{reward.Coins} coins`
	if reward.Gems > 0 then
		text ..= `  +{reward.Gems} gems`
	end
	return text
end

function LevelUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local levelUpRemote = remotes:WaitForChild("LevelUp")
	local claimRemote = remotes:WaitForChild("LevelClaim")

	-- MenuBar is gui ko naam se dhoondta hai: direct child TextButton nahi hona chahiye (warna bar me chala jata)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullLevel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Chip -----------------------------------------------------------------
	local chip = Instance.new("Frame")
	chip.Name = "LevelChip"
	chip.Position = UDim2.fromOffset(12, 60)
	chip.Size = UDim2.fromOffset(170, 34)
	chip.BackgroundColor3 = PANEL
	chip.Parent = gui
	corner(chip, 8)

	local chipLevel = label(chip, "Lv 1", 15, GOLD)
	chipLevel.Position = UDim2.fromOffset(8, 0)
	chipLevel.Size = UDim2.new(0, 52, 1, 0)
	chipLevel.TextXAlignment = Enum.TextXAlignment.Left

	local chipBack = Instance.new("Frame")
	chipBack.Position = UDim2.new(0, 60, 0.5, -5)
	chipBack.Size = UDim2.new(1, -70, 0, 10)
	chipBack.BackgroundColor3 = ROW
	chipBack.Parent = chip
	corner(chipBack, 5)

	local chipFill = Instance.new("Frame")
	chipFill.Size = UDim2.fromScale(0, 1)
	chipFill.BackgroundColor3 = GOLD
	chipFill.Parent = chipBack
	corner(chipFill, 5)

	local chipButton = Instance.new("TextButton")
	chipButton.Name = "ChipButton"
	chipButton.BackgroundTransparency = 1
	chipButton.Size = UDim2.fromScale(1, 1)
	chipButton.Text = ""
	chipButton.Parent = chip

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -2, 0, 2)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromRGB(230, 50, 50)
	dot.Visible = false
	dot.ZIndex = 2
	dot.Parent = chip
	corner(dot, 7)

	-- Panel ----------------------------------------------------------------
	local panel = Instance.new("Frame")
	panel.Name = "LevelPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, 470)
	panel.BackgroundColor3 = PANEL
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Player Level", 22, Color3.new(1, 1, 1))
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

	local levelBig = label(panel, "Level 1", 28, GOLD)
	levelBig.Position = UDim2.fromOffset(16, 46)
	levelBig.Size = UDim2.new(1, -32, 0, 34)
	levelBig.TextXAlignment = Enum.TextXAlignment.Left

	local xpText = label(panel, "", 14, MUTED, Enum.Font.Gotham)
	xpText.Position = UDim2.fromOffset(16, 82)
	xpText.Size = UDim2.new(1, -32, 0, 18)
	xpText.TextXAlignment = Enum.TextXAlignment.Left

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.fromOffset(16, 106)
	barBack.Size = UDim2.new(1, -32, 0, 14)
	barBack.BackgroundColor3 = ROW
	barBack.Parent = panel
	corner(barBack, 7)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = GOLD
	barFill.Parent = barBack
	corner(barFill, 7)

	local bonusText = label(panel, "", 14, GREEN)
	bonusText.Position = UDim2.fromOffset(16, 126)
	bonusText.Size = UDim2.new(1, -32, 0, 20)
	bonusText.TextXAlignment = Enum.TextXAlignment.Left

	local rewardsTitle = label(panel, "Level rewards", 16, Color3.new(1, 1, 1))
	rewardsTitle.Position = UDim2.fromOffset(16, 154)
	rewardsTitle.Size = UDim2.new(1, -32, 0, 22)
	rewardsTitle.TextXAlignment = Enum.TextXAlignment.Left

	local list = Instance.new("Frame")
	list.Position = UDim2.fromOffset(16, 180)
	list.Size = UDim2.new(1, -32, 0, ROWS * 34)
	list.BackgroundTransparency = 1
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows = {}
	for i = 1, ROWS do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundColor3 = ROW
		row.LayoutOrder = i
		row.Parent = list
		corner(row, 6)

		local name = label(row, "", 14, Color3.new(1, 1, 1))
		name.Position = UDim2.fromOffset(10, 0)
		name.Size = UDim2.new(0, 70, 1, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left

		local what = label(row, "", 13, GOLD)
		what.Position = UDim2.fromOffset(80, 0)
		what.Size = UDim2.new(1, -170, 1, 0)
		what.TextXAlignment = Enum.TextXAlignment.Left

		local status = label(row, "", 13, MUTED)
		status.AnchorPoint = Vector2.new(1, 0)
		status.Position = UDim2.new(1, -10, 0, 0)
		status.Size = UDim2.fromOffset(80, 30)
		status.TextXAlignment = Enum.TextXAlignment.Right

		rows[i] = { Frame = row, Name = name, What = what, Status = status }
	end

	local claimButton = Instance.new("TextButton")
	claimButton.AnchorPoint = Vector2.new(0.5, 1)
	claimButton.Position = UDim2.new(0.5, 0, 1, -44)
	claimButton.Size = UDim2.new(1, -32, 0, 40)
	claimButton.BackgroundColor3 = GREY
	claimButton.Text = "No rewards to claim"
	claimButton.Font = Enum.Font.GothamBold
	claimButton.TextSize = 15
	claimButton.TextColor3 = Color3.new(1, 1, 1)
	claimButton.Parent = panel
	corner(claimButton, 8)

	local parts = {}
	for _, kind in Levels.XPOrder do
		table.insert(parts, `{kind} +{Levels.XP[kind]}`)
	end
	local footer = label(panel, "XP: " .. table.concat(parts, "  |  "), 12, MUTED, Enum.Font.Gotham)
	footer.AnchorPoint = Vector2.new(0.5, 1)
	footer.Position = UDim2.new(0.5, 0, 1, -14)
	footer.Size = UDim2.new(1, -32, 0, 20)

	-- Level-up banner ----------------------------------------------------------
	local popup = Instance.new("Frame")
	popup.Name = "LevelUpBanner"
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.fromScale(0.5, 0.3)
	popup.Size = UDim2.fromOffset(340, 90)
	popup.BackgroundColor3 = PANEL
	popup.Visible = false
	popup.ZIndex = 5
	popup.Parent = gui
	corner(popup, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = popup
	local popupScale = Instance.new("UIScale")
	popupScale.Parent = popup

	local popupTitle = label(popup, "LEVEL UP!", 26, GOLD)
	popupTitle.Position = UDim2.fromOffset(10, 8)
	popupTitle.Size = UDim2.new(1, -20, 0, 36)
	popupTitle.ZIndex = 6

	local popupSub = label(popup, "", 14, Color3.new(1, 1, 1), Enum.Font.Gotham)
	popupSub.Position = UDim2.fromOffset(10, 46)
	popupSub.Size = UDim2.new(1, -20, 0, 36)
	popupSub.TextWrapped = true
	popupSub.ZIndex = 6

	-- Refresh --------------------------------------------------------------
	local function state()
		local lv = Levels.Clamp(player:GetAttribute("PlayerLevel"))
		local xp = math.max(0, tonumber(player:GetAttribute("PlayerXP")) or 0)
		local claimed = math.clamp(math.floor(tonumber(player:GetAttribute("PlayerClaimed")) or 1), 1, lv)
		return lv, xp, claimed
	end

	local function refresh()
		local lv, xp, claimed = state()
		local need = Levels.XpFor(lv)
		local frac = if need > 0 then math.clamp(xp / need, 0, 1) else 1

		chipLevel.Text = `Lv {lv}`
		chipFill.Size = UDim2.fromScale(frac, 1)
		dot.Visible = lv > claimed

		levelBig.Text = if lv >= Levels.MaxLevel then `Level {lv} (MAX)` else `Level {lv}`
		xpText.Text = if need > 0 then `XP {math.floor(xp)} / {need}` else "Max level reached!"
		barFill.Size = UDim2.fromScale(frac, 1)
		bonusText.Text = string.format("Coin bonus from levels: +%.1f%%", Levels.CoinBonus(lv) * 100)

		local pendingCoins, pendingGems = 0, 0
		for level = claimed + 1, lv do
			local reward = Levels.Reward(level)
			pendingCoins += reward.Coins
			pendingGems += reward.Gems
		end

		for i, row in rows do
			local level = claimed + i
			row.Frame.Visible = level <= Levels.MaxLevel
			if level <= Levels.MaxLevel then
				row.Name.Text = `Level {level}`
				row.What.Text = rewardText(level)
				if level <= lv then
					row.Status.Text = "Ready!"
					row.Status.TextColor3 = GREEN
				else
					row.Status.Text = "Locked"
					row.Status.TextColor3 = MUTED
				end
			end
		end
		rewardsTitle.Text = if claimed >= Levels.MaxLevel then "All level rewards claimed!" else "Level rewards"

		if lv > claimed then
			local text = `Claim {lv - claimed} reward(s): +{pendingCoins} coins`
			if pendingGems > 0 then
				text ..= ` +{pendingGems} gems`
			end
			claimButton.Text = text
			claimButton.BackgroundColor3 = GREEN
		else
			claimButton.Text = "No rewards to claim"
			claimButton.BackgroundColor3 = GREY
		end
	end

	local token = 0
	local function showLevelUp(level: number, gained: number)
		popupTitle.Text = if gained > 1 then `LEVEL UP x{gained}!  Level {level}` else `LEVEL UP!  Level {level}`
		popupSub.Text = string.format("Coin bonus is now +%.1f%%. Open the Lv chip to claim your reward.", Levels.CoinBonus(level) * 100)
		token += 1
		local mine = token
		popup.Visible = true
		popupScale.Scale = 0.6
		TweenService:Create(popupScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(3.5, function()
			if token == mine then
				popup.Visible = false
			end
		end)
	end

	chipButton.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
	end)
	close.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
	claimButton.MouseButton1Click:Connect(function()
		local lv, _, claimed = state()
		if lv > claimed then
			claimRemote:FireServer()
		end
	end)
	levelUpRemote.OnClientEvent:Connect(function(level, gained)
		showLevelUp(Levels.Clamp(level), math.max(1, tonumber(gained) or 1))
	end)

	for _, name in { "PlayerLevel", "PlayerXP", "PlayerClaimed" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return LevelUI
