--!nonstrict
-- ClaimFX (change3): "Claim" / "Claim!" buttons (Quests, Missions, Daily ...) jab inaam lene layak hon to halki chamak ke saath
-- dhadakte hain (dhyan kheenchne ke liye). Claimed / Done / progress (3/5) par chamak band. Dabane ka scale / sound UIPolish pehle se deta hai.
-- Sirf dikhawat. Button ka kaam (OnClick) wahi rehta hai. "ReduceMotion" par chamak band.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ClaimFX = {}

local player = Players.LocalPlayer
local watched = setmetatable({}, { __mode = "k" })

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function claimable(button: TextButton): boolean
	local text = button.Text
	return (text == "Claim" or text == "Claim!" or text == "Claim All") and button.Active
end

local function refresh(button: TextButton)
	local glow = button:FindFirstChild("ClaimGlow")
	if claimable(button) and not reduced() then
		if not glow then
			glow = Instance.new("Frame")
			glow.Name = "ClaimGlow"
			glow.Size = UDim2.fromScale(1, 1)
			glow.BackgroundColor3 = Color3.new(1, 1, 1)
			glow.BackgroundTransparency = 0.92
			glow.BorderSizePixel = 0
			glow.Active = false
			glow.ZIndex = button.ZIndex
			local corner = button:FindFirstChildOfClass("UICorner")
			local c = Instance.new("UICorner")
			c.CornerRadius = if corner then corner.CornerRadius else UDim.new(0, 8)
			c.Parent = glow
			glow.Parent = button
			TweenService:Create(glow, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.72 }):Play()
		end
	elseif glow then
		glow:Destroy()
	end
end

local function watch(inst: Instance)
	if not inst:IsA("TextButton") or watched[inst] then
		return
	end
	if inst.Name ~= "Claim" and string.sub(inst.Text, 1, 5) ~= "Claim" then
		return
	end
	watched[inst] = true
	refresh(inst)
	inst:GetPropertyChangedSignal("Text"):Connect(function()
		refresh(inst)
	end)
	inst:GetPropertyChangedSignal("Active"):Connect(function()
		refresh(inst)
	end)
end

local function watchGui(gui: Instance)
	if not gui:IsA("ScreenGui") or string.sub(gui.Name, 1, 9) ~= "Housefull" then
		return
	end
	for _, d in gui:GetDescendants() do
		watch(d)
	end
	gui.DescendantAdded:Connect(watch)
end

function ClaimFX.Init()
	local playerGui = player:WaitForChild("PlayerGui")
	for _, gui in playerGui:GetChildren() do
		watchGui(gui)
	end
	playerGui.ChildAdded:Connect(watchGui)
end

return ClaimFX
