--!nonstrict
-- UIMotion (change5): "Housefull*" ScreenGui ke bade panels jab khulte hain to smooth pop-in.
-- Purani UIs ko chhue baghair kaam karta hai (Visible badalne par sunta hai).
--   Panel par UIScale nahi hai  -> chhota se bada pop (MotionScale)
--   Panel par UIScale hai (UIKit.Panel / phone fit) -> unka scale nahi chhedta, Position se halka upar slide
-- Buttons ke hover / press / click UIPolish pehle se karta hai, toast / counters / progress bars pehle se animated hain.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Sfx)

local UIMotion = {}

local OPEN_SLIDE = 18 -- pixels
local goals = setmetatable({}, { __mode = "k" })
local running = setmetatable({}, { __mode = "k" })

local function reduced(): boolean
	return Players.LocalPlayer:GetAttribute("ReduceMotion") == true
end

-- Panel jaisa bada frame (poori screen ka overlay nahi)
local function isPanelLike(frame): boolean
	local parent = frame.Parent
	if not parent or not parent:IsA("ScreenGui") then
		return false
	end
	local abs = frame.AbsoluteSize
	local wide = abs.X >= 280 or frame.Size.X.Offset >= 280
	local tall = abs.Y >= 240 or frame.Size.Y.Offset >= 240
	if not (wide and tall) then
		return false
	end
	if frame.Size.X.Scale >= 0.9 and frame.Size.Y.Scale >= 0.9 then
		return false
	end
	return true
end

local function popScale(scale)
	scale.Scale = 0.9
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function slideUp(frame)
	local previous = running[frame]
	if previous then
		previous:Cancel()
		running[frame] = nil
		local old = goals[frame]
		if old then
			frame.Position = old
		end
	end
	local goal = frame.Position
	goals[frame] = goal
	frame.Position = goal + UDim2.fromOffset(0, OPEN_SLIDE)
	local tween = TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal })
	running[frame] = tween
	tween.Completed:Connect(function()
		if running[frame] == tween then
			running[frame] = nil
		end
	end)
	tween:Play()
end

local function onShown(frame)
	if not frame.Visible or reduced() or not isPanelLike(frame) then
		return
	end
	local ours = frame:FindFirstChild("MotionScale")
	if ours then
		popScale(ours)
	elseif frame:FindFirstChildOfClass("UIScale") then
		slideUp(frame)
	else
		local scale = Instance.new("UIScale")
		scale.Name = "MotionScale"
		scale.Parent = frame
		popScale(scale)
	end
	Sfx.Play("Open")
end

local function watch(frame)
	if not frame:IsA("Frame") or frame:GetAttribute("MotionWatched") then
		return
	end
	frame:SetAttribute("MotionWatched", true)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		onShown(frame)
	end)
end

local function watchGui(gui)
	if not gui:IsA("ScreenGui") or string.sub(gui.Name, 1, 9) ~= "Housefull" then
		return
	end
	for _, child in gui:GetChildren() do
		watch(child)
	end
	gui.ChildAdded:Connect(watch)
end

-- Kisi bhi GuiObject par chhota "pop" (dusre modules ke liye)
function UIMotion.Pop(object: GuiObject, from: number?)
	if reduced() then
		return
	end
	local scale = object:FindFirstChild("PopScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PopScale"
		scale.Parent = object
	end
	scale.Scale = from or 0.85
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UIMotion.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, gui in playerGui:GetChildren() do
		watchGui(gui)
	end
	playerGui.ChildAdded:Connect(watchGui)
end

return UIMotion
