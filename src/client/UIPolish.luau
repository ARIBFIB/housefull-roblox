--!nonstrict
-- UIPolish (change7): har Housefull button ko border, hover, press, sound, disabled-state aur double-click guard deta hai.
-- Purani UIs ko chhue baghair kaam karta hai (DescendantAdded se naye buttons bhi pakadta hai).
-- "Unavailable" button: Attribute Disabled = true (UIKit.SetEnabled) ya text "Need..." / "MAX" / "Done" / "Locked".
-- Aise button par hover / press animation nahi, "Disabled" sound, aur DisabledReason ho to toast me wajah.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Sfx = require(script.Parent.Sfx)
local Toast = require(script.Parent.Toast)

local UIPolish = {}

local HOVER_SCALE = 1.04
local PRESS_SCALE = 0.94
local CLICK_LOCK_SECONDS = 0.25
local TWEEN = TweenInfo.new(Theme.Anim.Fast, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SOUND_GAP = { Hover = 0.12, Disabled = 0.25 } -- baqi sounds ka gap 0.04s

local hasMouse = UserInputService.MouseEnabled
local lastSound = {}

-- Sound clutter se bachne ke liye: ek hi naam ka sound jaldi jaldi nahi bajta
local function play(name: string)
	local now = os.clock()
	local gap = SOUND_GAP[name] or 0.04
	if lastSound[name] and now - lastSound[name] < gap then
		return
	end
	lastSound[name] = now
	Sfx.Play(name)
end

local function isUnavailable(button): boolean
	if button:GetAttribute("Disabled") == true then
		return true
	end
	local text = button.Text
	if text == "MAX" or text == "Done" then
		return true
	end
	return string.sub(text, 1, 4) == "Need" or string.find(text, "Locked", 1, true) ~= nil
end

-- Button ke text se sound ka type
local function soundFor(button): string
	local text = string.lower(button.Text)
	if string.find(text, "^claim") or string.find(text, "^collect") then
		return "Claim"
	end
	for _, prefix in { "^learn", "^buy", "^upgrade", "^evolve", "^unlock", "^spin" } do
		if string.find(text, prefix) then
			return "Purchase"
		end
	end
	if string.find(text, "^confirm") or string.find(text, "tap again", 1, true) then
		return "Confirm"
	end
	return "Click"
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

	-- Halka border (sirf agar button pe apna UIStroke nahi aur background dikhta hai)
	local stroke = nil
	if not button:FindFirstChildOfClass("UIStroke") and button.BackgroundTransparency < 0.9 then
		stroke = Instance.new("UIStroke")
		stroke.Name = "PolishStroke"
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Transparency = 0.78
		stroke.Thickness = 1
		stroke.Parent = button
	end

	local hovering = false
	local function to(value)
		TweenService:Create(scale, TWEEN, { Scale = value }):Play()
	end
	local function glow(on: boolean)
		if stroke then
			local goal = if on then { Transparency = 0.35, Thickness = 2, Color = Color3.new(1, 1, 1) } else { Transparency = 0.78, Thickness = 1, Color = Color3.new(0, 0, 0) }
			TweenService:Create(stroke, TWEEN, goal):Play()
		end
	end

	if hasMouse then
		button.MouseEnter:Connect(function()
			if isUnavailable(button) then
				return
			end
			hovering = true
			to(HOVER_SCALE)
			glow(true)
			play("Hover")
		end)
		button.MouseLeave:Connect(function()
			hovering = false
			to(1)
			glow(false)
		end)
	end
	button.MouseButton1Down:Connect(function()
		if isUnavailable(button) then
			return
		end
		to(PRESS_SCALE)
	end)
	button.MouseButton1Up:Connect(function()
		to(if hovering then HOVER_SCALE else 1)
	end)

	-- Click: sound + chhota lock taake double-click se duplicate action na ho
	button.Activated:Connect(function()
		if isUnavailable(button) then
			local reason = button:GetAttribute("DisabledReason")
			if type(reason) == "string" and reason ~= "" then
				Toast.Show(reason)
			else
				play("Disabled")
			end
			return
		end
		play(soundFor(button))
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
