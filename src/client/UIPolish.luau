--!nonstrict
-- UIPolish (change19): har Housefull button ko hover / press / sound / double-click guard deta hai.
-- Purani UIs ko chhue baghair kaam karta hai (DescendantAdded se naye buttons bhi pakadta hai).

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIPolish = {}

-- Click sound. Pasand na aaye to yahan koi aur Roblox sound id daal do ("" = sound band).
local CLICK_SOUND_ID = "rbxassetid://6895079853"
local CLICK_VOLUME = 0.4

local HOVER_SCALE = 1.05
local PRESS_SCALE = 0.94
local CLICK_LOCK_SECONDS = 0.25
local TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local hasMouse = UserInputService.MouseEnabled
local clickSound = nil

local function playClick()
	if CLICK_SOUND_ID == "" or Players.LocalPlayer:GetAttribute("SfxOff") == true then
		return
	end
	if not clickSound then
		clickSound = Instance.new("Sound")
		clickSound.Name = "HousefullClick"
		clickSound.SoundId = CLICK_SOUND_ID
		clickSound.Volume = CLICK_VOLUME
		clickSound.Parent = SoundService
	end
	clickSound:Play()
end

local function polish(button)
	if not button:IsA("TextButton") or button.Name == "NoPolish" then
		return
	end
	if button:GetAttribute("Polished") then
		return
	end
	button:SetAttribute("Polished", true)

	local scale = Instance.new("UIScale")
	scale.Name = "PolishScale"
	scale.Parent = button

	local hovering = false
	local function to(value)
		TweenService:Create(scale, TWEEN, { Scale = value }):Play()
	end

	if hasMouse then
		button.MouseEnter:Connect(function()
			hovering = true
			to(HOVER_SCALE)
		end)
		button.MouseLeave:Connect(function()
			hovering = false
			to(1)
		end)
	end
	button.MouseButton1Down:Connect(function()
		to(PRESS_SCALE)
	end)
	button.MouseButton1Up:Connect(function()
		to(if hovering then HOVER_SCALE else 1)
	end)

	-- Click: sound + chhota lock taake double-click se duplicate action na ho
	button.Activated:Connect(function()
		playClick()
		if button:GetAttribute("Locked") then
			return
		end
		button:SetAttribute("Locked", true)
		button.Interactable = false
		task.delay(CLICK_LOCK_SECONDS, function()
			if button.Parent then
				button.Interactable = true
			end
			button:SetAttribute("Locked", nil)
		end)
	end)
end

local function watch(gui)
	if not gui:IsA("ScreenGui") or string.sub(gui.Name, 1, 9) ~= "Housefull" then
		return
	end
	for _, d in gui:GetDescendants() do
		polish(d)
	end
	gui.DescendantAdded:Connect(polish)
end

function UIPolish.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, gui in playerGui:GetChildren() do
		watch(gui)
	end
	playerGui.ChildAdded:Connect(watch)
end

return UIPolish