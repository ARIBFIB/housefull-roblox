--!nonstrict
-- SettingsUI (change8): sound / music on-off, ab UIKit Toggle + Slider se. Session-only (save nahi hota).
-- Sound state Player attributes me: "SfxOff", "MusicOff" (on/off, SettingsSync save karta hai), "SfxVolume" (0..1, sirf is session ke liye).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local UIKit = require(script.Parent.UIKit)

local SettingsUI = {}

-- Background music: yahan Roblox audio id daalo, jaise "rbxassetid://123456". "" = music nahi.
local MUSIC_ID = ""
local MUSIC_VOLUME = 0.25

-- change58: zone music shared/Assets.luau se (AudioDirector). Koi Id bhara ho to Music toggle dikhao.
local HAS_MUSIC = MUSIC_ID ~= ""
do
	local ok, Assets = pcall(function()
		return require(ReplicatedStorage.Shared.Assets)
	end)
	if ok and type(Assets) == "table" then
		for _, entry in Assets.Music do
			if Assets.Url(entry.Id) ~= "" then
				HAS_MUSIC = true
			end
		end
	end
end

local ROW_HEIGHT = 48
local GAP = Theme.Space.S

function SettingsUI.Init()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSettings"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "SettingsToggle", Text = "Settings", Variant = "Neutral" })

	local rowCount = if HAS_MUSIC then 3 else 2
	local panelHeight = 54 + rowCount * (ROW_HEIGHT + GAP) + 60
	local panel, content = UIKit.Panel(gui, {
		Name = "SettingsPanel",
		Title = "Settings",
		Size = UDim2.fromOffset(340, panelHeight),
	})

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = content

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- ON/OFF row: Toggle on = chalu. Attribute "...Off" ka ulta.
	local function makeToggleRow(text, attribute)
		local card = UIKit.Card(content, { Name = "Row_" .. attribute, Height = ROW_HEIGHT, LayoutOrder = nextOrder() })
		local name = UIKit.Text(card, text, "Item")
		name.Position = UDim2.fromOffset(12, 0)
		name.Size = UDim2.new(1, -80, 1, 0)

		local sw = UIKit.Toggle(card, player:GetAttribute(attribute) ~= true, function(on)
			player:SetAttribute(attribute, not on)
		end)
		sw.Button.AnchorPoint = Vector2.new(1, 0.5)
		sw.Button.Position = UDim2.new(1, -12, 0.5, 0)

		-- Server se saved value baad me aaye to switch bhi badal jaye (silent: dubara save nahi)
		player:GetAttributeChangedSignal(attribute):Connect(function()
			sw.Set(player:GetAttribute(attribute) ~= true, true)
		end)
	end

	makeToggleRow("Sound effects", "SfxOff")
	if HAS_MUSIC then
		makeToggleRow("Music", "MusicOff")
	end

	-- Volume slider (touch par bhi chalta hai)
	local volumeCard = UIKit.Card(content, { Name = "Row_Volume", Height = ROW_HEIGHT, LayoutOrder = nextOrder() })
	local volumeName = UIKit.Text(volumeCard, "Volume", "Item")
	volumeName.Position = UDim2.fromOffset(12, 0)
	volumeName.Size = UDim2.new(0, 70, 1, 0)
	local startVolume = player:GetAttribute("SfxVolume")
	if type(startVolume) ~= "number" then
		startVolume = 1
	end
	local slider = UIKit.Slider(volumeCard, {
		Min = 0,
		Max = 100,
		Step = 5,
		Value = math.floor(startVolume * 100 + 0.5),
		Format = function(v)
			return `{v}%`
		end,
		OnChanged = function(v)
			player:SetAttribute("SfxVolume", v / 100)
		end,
	})
	slider.Frame.Position = UDim2.fromOffset(86, 0)
	slider.Frame.Size = UDim2.new(1, -98, 1, 0)

	local info = UIKit.Text(content, "Daily Reward aur Quests har din 5:00 AM Pakistan time par naye hote hain.", "Desc", Theme.Colors.Muted)
	info.LayoutOrder = nextOrder()
	info.TextWrapped = true
	info.TextTruncate = Enum.TextTruncate.None
	info.Size = UDim2.new(1, 0, 0, 40)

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
end

return SettingsUI
