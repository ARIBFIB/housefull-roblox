--!nonstrict
-- SettingsUI (change20): sound / music on-off. Session-only (save nahi hota).
-- Sound state Player attributes me rehti hai: "SfxOff", "MusicOff".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Theme = require(ReplicatedStorage.Shared.Theme)

local SettingsUI = {}

-- Background music: yahan Roblox audio id daalo, jaise "rbxassetid://123456". "" = music nahi.
local MUSIC_ID = ""
local MUSIC_VOLUME = 0.25

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Theme.Font.Bold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = parent
	return l
end

function SettingsUI.Init()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSettings"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar is button ko apni bar me le jayega
	local toggle = Instance.new("TextButton")
	toggle.Text = "Settings"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = Color3.fromRGB(20, 20, 20)
	toggle.BackgroundColor3 = Theme.Colors.Neutral
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "SettingsPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(340, 270)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Settings", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -70, 0, 30)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.Text = "X"
	close.Font = Theme.Font.Bold
	close.TextSize = 16
	close.TextColor3 = Color3.fromRGB(20, 20, 20)
	close.BackgroundColor3 = Theme.Colors.Bad
	close.Parent = panel
	corner(close, 8)

	-- ON/OFF rows
	local function makeRow(y, text, attribute)
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(12, y)
		row.Size = UDim2.new(1, -24, 0, 48)
		row.BackgroundColor3 = Theme.Colors.PanelAlt
		row.Parent = panel
		corner(row, 8)

		local name = label(row, text, 16, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(12, 0)
		name.Size = UDim2.new(0.55, 0, 1, 0)

		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -10, 0.5, 0)
		button.Size = UDim2.fromOffset(84, 32)
		button.Font = Theme.Font.Bold
		button.TextSize = 15
		button.TextColor3 = Color3.fromRGB(20, 20, 20)
		button.Parent = row
		corner(button, 8)

		local function refresh()
			local off = player:GetAttribute(attribute) == true
			button.Text = if off then "OFF" else "ON"
			button.BackgroundColor3 = if off then Theme.Colors.Bad else Theme.Colors.Good
		end
		refresh()
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
		button.Activated:Connect(function()
			player:SetAttribute(attribute, player:GetAttribute(attribute) ~= true)
			refresh()
		end)
	end

	local y = 56
	makeRow(y, "Sound effects", "SfxOff")
	y += 56
	if MUSIC_ID ~= "" then
		makeRow(y, "Music", "MusicOff")
		y += 56
	end

	local info = label(
		panel,
		"Daily Reward aur Quests har din 5:00 AM Pakistan time par naye hote hain.",
		13,
		Theme.Colors.Muted,
		Theme.Font.Regular
	)
	info.Position = UDim2.fromOffset(16, y + 4)
	info.Size = UDim2.new(1, -32, 0, 40)

	-- Music
	if MUSIC_ID ~= "" then
		local music = Instance.new("Sound")
		music.Name = "HousefullMusic"
		music.SoundId = MUSIC_ID
		music.Volume = MUSIC_VOLUME
		music.Looped = true
		music.Parent = SoundService
		music:Play()
		player:GetAttributeChangedSignal("MusicOff"):Connect(function()
			if player:GetAttribute("MusicOff") == true then
				music:Pause()
			else
				music:Resume()
			end
		end)
	end

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
end

return SettingsUI