--!nonstrict
-- UIKit (change7): reusable UI components. Nayi screens inhi se banao taake poora game ek jaisa dikhe.
-- Colors / sizes / fonts Theme se aate hain (src/shared/Theme.luau). Hover / press / sound UIPolish deta hai.
--
--   local UIKit = require(script.Parent.UIKit)
--   local b = UIKit.Button(parent, { Text = "Claim", Variant = "Success", OnClick = function() ... end })
--   UIKit.SetEnabled(b, coins >= cost, "Need 500 coins")     -- disabled + wajah (click par toast)
--   local bar = UIKit.ProgressBar(parent, {}); bar.Set(30, 100)
--   UIKit.Confirm({ Title = "Reset?", Body = "...", ConfirmText = "Reset", Variant = "Danger", OnConfirm = function() end })

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Sfx = require(script.Parent.Sfx)
local Toast = require(script.Parent.Toast)

local UIKit = {}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or Theme.Radii.Md)
	c.Parent = inst
	return c
end

local function stroke(inst, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.Parent = inst
	return s
end

local function tween(inst, props, duration)
	local t = TweenService:Create(inst, TweenInfo.new(duration or Theme.Anim.Normal, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function playerGui()
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

UIKit.Corner = corner
UIKit.Stroke = stroke
UIKit.Tween = tween

-- ---------------------------------------------------------------- Text
-- style = Theme.Type ka naam (Heading, Section, Sub, Body, Desc, Button, Currency, Item, Level, Notice, Small)
function UIKit.Text(parent, text, style, color)
	local t = Theme.Type[style or "Body"] or Theme.Type.Body
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = t.Font
	label.TextSize = t.Size
	label.TextColor3 = color or Theme.Colors.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

-- ---------------------------------------------------------------- Buttons
local function variantOf(button)
	return Theme.Variants[button:GetAttribute("Variant") or "Primary"] or Theme.Variants.Primary
end

-- Maujooda TextButton ko design system ka variant do
function UIKit.StyleButton(button, variant)
	local v = Theme.Variants[variant or "Primary"] or Theme.Variants.Primary
	button:SetAttribute("Variant", variant or "Primary")
	button.AutoButtonColor = false
	button.Font = Theme.Type.Button.Font
	button.TextSize = Theme.Type.Button.Size
	button.TextWrapped = true
	if not button:FindFirstChildOfClass("UICorner") then
		corner(button, Theme.Radii.Md)
	end
	if button:GetAttribute("Disabled") == true then
		button.BackgroundColor3 = Theme.Colors.Disabled
		button.TextColor3 = Theme.Colors.DisabledText
	else
		button.BackgroundColor3 = v.Bg
		button.TextColor3 = v.Text
	end
	return button
end

-- props: Text, Variant, Size, Position, LayoutOrder, Name, OnClick, Enabled (false = disabled), Reason
function UIKit.Button(parent, props)
	props = props or {}
	local button = Instance.new("TextButton")
	button.Name = props.Name or "Button"
	button.Text = props.Text or ""
	button.Size = props.Size or UDim2.fromOffset(Theme.Button.Width, Theme.Button.Height)
	if props.Position then
		button.Position = props.Position
	end
	if props.AnchorPoint then
		button.AnchorPoint = props.AnchorPoint
	end
	button.LayoutOrder = props.LayoutOrder or 0
	button.Parent = parent
	UIKit.StyleButton(button, props.Variant)
	if props.Enabled == false then
		UIKit.SetEnabled(button, false, props.Reason)
	end
	if props.OnClick then
		button.Activated:Connect(function()
			if button:GetAttribute("Disabled") == true then
				return
			end
			props.OnClick()
		end)
	end
	return button
end

-- Disabled: muted rang, hover / press animation nahi (UIPolish), click par reason ka toast
function UIKit.SetEnabled(button, enabled: boolean, reason: string?)
	button:SetAttribute("Disabled", not enabled)
	button:SetAttribute("DisabledReason", if enabled then nil else reason)
	local v = variantOf(button)
	if enabled then
		tween(button, { BackgroundColor3 = v.Bg, TextColor3 = v.Text }, Theme.Anim.Fast)
	else
		tween(button, { BackgroundColor3 = Theme.Colors.Disabled, TextColor3 = Theme.Colors.DisabledText }, Theme.Anim.Fast)
	end
end

-- Loading: "Loading..." dots, jab tak SetLoading(button, false) na ho input band
function UIKit.SetLoading(button, on: boolean)
	if on then
		if button:GetAttribute("Loading") then
			return
		end
		button:SetAttribute("Loading", true)
		button:SetAttribute("LoadingText", button.Text)
		UIKit.SetEnabled(button, false)
		task.spawn(function()
			local n = 0
			while button.Parent and button:GetAttribute("Loading") do
				n = n % 3 + 1
				button.Text = "Loading" .. string.rep(".", n)
				task.wait(0.3)
			end
		end)
	else
		if not button:GetAttribute("Loading") then
			return
		end
		button:SetAttribute("Loading", nil)
		button.Text = button:GetAttribute("LoadingText") or button.Text
		button:SetAttribute("LoadingText", nil)
		UIKit.SetEnabled(button, true)
	end
end

-- Chhota feedback: "success" (hara flash) ya "fail" (halka hilna + sound)
function UIKit.Flash(button, kind: string)
	if kind == "success" then
		Sfx.Play("Confirm")
		local original = button.BackgroundColor3
		button.BackgroundColor3 = Theme.Colors.Success
		tween(button, { BackgroundColor3 = original }, Theme.Anim.Slow)
	else
		Sfx.Play("Fail")
		task.spawn(function()
			for _, r in { -4, 4, -3, 3, 0 } do
				tween(button, { Rotation = r }, 0.05).Completed:Wait()
			end
		end)
	end
end

-- ---------------------------------------------------------------- Cards and panels
-- props: Name, Size, Height, LayoutOrder, Padding
function UIKit.Card(parent, props)
	props = props or {}
	local card = Instance.new("Frame")
	card.Name = props.Name or "Card"
	card.Size = props.Size or UDim2.new(1, 0, 0, props.Height or 72)
	card.BackgroundColor3 = Theme.Colors.SurfaceAlt
	card.LayoutOrder = props.LayoutOrder or 0
	card.Parent = parent
	corner(card, Theme.Radii.Lg)
	stroke(card, Theme.Colors.Border, 1, 0.5).Name = "CardStroke"
	if props.Padding then
		local pad = Instance.new("UIPadding")
		local p = UDim.new(0, props.Padding)
		pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = p, p, p, p
		pad.Parent = card
	end
	return card
end

function UIKit.SetSelected(card, selected: boolean)
	local s = card:FindFirstChild("CardStroke")
	if s then
		tween(s, {
			Color = if selected then Theme.Colors.Primary else Theme.Colors.Border,
			Thickness = if selected then 2 else 1,
			Transparency = if selected then 0 else 0.5,
		}, Theme.Anim.Fast)
	end
end

-- Panel: title + close button. Returns panel, content (title ke neeche ka Frame).
-- props: Name, Size, Title, OnClose
function UIKit.Panel(parent, props)
	props = props or {}
	local panel = Instance.new("Frame")
	panel.Name = props.Name or "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = props.Size or UDim2.fromOffset(420, 500)
	panel.BackgroundColor3 = Theme.Colors.Surface
	panel.Visible = false
	panel.Parent = parent
	corner(panel, Theme.Radii.Lg)
	stroke(panel, Theme.Colors.Border, 1, 0.4)

	local title = UIKit.Text(panel, props.Title or "", "Heading")
	title.Position = UDim2.fromOffset(Theme.Space.L, Theme.Space.M)
	title.Size = UDim2.new(0.6, 0, 0, 30)

	local close = UIKit.Button(panel, {
		Name = "Close",
		Text = "X",
		Variant = "Danger",
		Size = UDim2.fromOffset(32, 32),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Theme.Space.M, 0, Theme.Space.M),
		OnClick = function()
			panel.Visible = false
			if props.OnClose then
				props.OnClose()
			end
		end,
	})
	close.Name = "Close"

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromOffset(Theme.Space.M, 54)
	content.Size = UDim2.new(1, -Theme.Space.M * 2, 1, -66)
	content.Parent = panel
	return panel, content
end

-- ---------------------------------------------------------------- Progress bar
-- props: Height, Color, Markers (0..1 ke numbers: reward milestones), ShowText
-- Returns { Frame = track, Set = function(value, goal, text) }
function UIKit.ProgressBar(parent, props)
	props = props or {}
	local track = Instance.new("Frame")
	track.Name = "ProgressBar"
	track.Size = props.Size or UDim2.new(1, 0, 0, props.Height or 12)
	track.BackgroundColor3 = Theme.Colors.Track
	track.Parent = parent
	corner(track, Theme.Radii.Pill)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = props.Color or Theme.Colors.Accent
	fill.Parent = track
	corner(fill, Theme.Radii.Pill)

	for _, m in props.Markers or {} do
		local mark = Instance.new("Frame")
		mark.AnchorPoint = Vector2.new(0.5, 0)
		mark.Position = UDim2.fromScale(math.clamp(m, 0, 1), 0)
		mark.Size = UDim2.new(0, 2, 1, 0)
		mark.BackgroundColor3 = Theme.Colors.Border
		mark.BorderSizePixel = 0
		mark.Parent = track
	end

	local text = nil
	if props.ShowText then
		text = UIKit.Text(track, "", "Small")
		text.Size = UDim2.fromScale(1, 1)
		text.TextXAlignment = Enum.TextXAlignment.Center
	end

	local bar = { Frame = track }
	function bar.Set(value: number, goal: number, label: string?)
		local ratio = math.clamp(value / math.max(1, goal), 0, 1)
		tween(fill, {
			Size = UDim2.fromScale(ratio, 1),
			BackgroundColor3 = if ratio >= 1 then Theme.Colors.Success else (props.Color or Theme.Colors.Accent),
		}, Theme.Anim.Normal)
		if text then
			text.Text = label or `{math.floor(value)}/{math.floor(goal)}`
		end
	end
	return bar
end

-- ---------------------------------------------------------------- Toggle
-- Returns { Button, Set(on, silent), Get() }
function UIKit.Toggle(parent, initial: boolean, onChanged)
	local button = Instance.new("TextButton")
	button.Name = "Toggle"
	button.Text = ""
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(48, 26)
	button.Parent = parent
	corner(button, Theme.Radii.Pill)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(20, 20)
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Parent = button
	corner(knob, Theme.Radii.Pill)

	local state = initial == true
	local api = { Button = button }

	local function render(animate: boolean)
		local pos = if state then UDim2.new(1, -23, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
		local color = if state then Theme.Colors.Success else Theme.Colors.Disabled
		if animate then
			tween(knob, { Position = pos }, Theme.Anim.Fast)
			tween(button, { BackgroundColor3 = color }, Theme.Anim.Fast)
		else
			knob.Position = pos
			button.BackgroundColor3 = color
		end
	end

	function api.Set(on: boolean, silent: boolean?)
		state = on == true
		render(true)
		if not silent and onChanged then
			onChanged(state)
		end
	end
	function api.Get()
		return state
	end

	button.Activated:Connect(function()
		api.Set(not state)
	end)
	render(false)
	return api
end

-- ---------------------------------------------------------------- Tooltip (mouse hover)
local tooltipLabel = nil

local function ensureTooltip()
	if tooltipLabel then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullTooltip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.Parent = playerGui()

	tooltipLabel = Instance.new("TextLabel")
	tooltipLabel.AutomaticSize = Enum.AutomaticSize.XY
	tooltipLabel.Size = UDim2.fromOffset(0, 0)
	tooltipLabel.AnchorPoint = Vector2.new(0, 1)
	tooltipLabel.BackgroundColor3 = Theme.Colors.Surface
	tooltipLabel.TextColor3 = Theme.Colors.Text
	tooltipLabel.Font = Theme.Type.Desc.Font
	tooltipLabel.TextSize = 13
	tooltipLabel.TextWrapped = true
	tooltipLabel.Visible = false
	tooltipLabel.Parent = gui
	corner(tooltipLabel, Theme.Radii.Sm)
	stroke(tooltipLabel, Theme.Colors.Border, 1, 0.3)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = tooltipLabel
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(240, 200)
	limit.Parent = tooltipLabel
end

-- text string ya function (jo string lautaye)
function UIKit.Tooltip(target, text)
	ensureTooltip()
	target.MouseEnter:Connect(function()
		tooltipLabel.Text = if type(text) == "function" then text() else text
		tooltipLabel.Position = UDim2.fromOffset(target.AbsolutePosition.X, target.AbsolutePosition.Y - 6)
		tooltipLabel.Visible = true
	end)
	target.MouseLeave:Connect(function()
		tooltipLabel.Visible = false
	end)
end

-- ---------------------------------------------------------------- Rarity
function UIKit.RarityColor(rarity: string)
	return Theme.Rarity[rarity] or Theme.Colors.Neutral
end

function UIKit.RarityBadge(parent, rarity: string)
	local badge = Instance.new("TextLabel")
	badge.Name = "RarityBadge"
	badge.Text = rarity
	badge.Font = Theme.Type.Small.Font
	badge.TextSize = Theme.Type.Small.Size
	badge.TextColor3 = Theme.Colors.OnBright
	badge.BackgroundColor3 = UIKit.RarityColor(rarity)
	badge.AutomaticSize = Enum.AutomaticSize.X
	badge.Size = UDim2.fromOffset(0, 16)
	badge.Parent = parent
	corner(badge, Theme.Radii.Pill)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = badge
	return badge
end

-- ---------------------------------------------------------------- Confirm modal
-- props: Title, Body, ConfirmText, CancelText, Variant (confirm button), OnConfirm, OnCancel
-- Returns close function
function UIKit.Confirm(props)
	props = props or {}
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullModal"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.Parent = playerGui()

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.Active = true -- piche ke buttons band
	overlay.Parent = gui
	tween(overlay, { BackgroundTransparency = 0.45 }, Theme.Anim.Normal)

	local dialog = Instance.new("Frame")
	dialog.AnchorPoint = Vector2.new(0.5, 0.5)
	dialog.Position = UDim2.fromScale(0.5, 0.5)
	dialog.Size = UDim2.fromOffset(340, 0)
	dialog.AutomaticSize = Enum.AutomaticSize.Y
	dialog.BackgroundColor3 = Theme.Colors.Surface
	dialog.Parent = gui
	corner(dialog, Theme.Radii.Lg)
	stroke(dialog, Theme.Colors.Border, 1, 0.3)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(360, 600)
	limit.Parent = dialog

	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, Theme.Space.L), UDim.new(0, Theme.Space.L)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, Theme.Space.L), UDim.new(0, Theme.Space.L)
	pad.Parent = dialog
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, Theme.Space.M)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = dialog

	local title = UIKit.Text(dialog, props.Title or "Are you sure?", "Heading")
	title.LayoutOrder = 1
	title.Size = UDim2.new(1, 0, 0, 30)

	local body = UIKit.Text(dialog, props.Body or "", "Body", Theme.Colors.Muted)
	body.LayoutOrder = 2
	body.TextWrapped = true
	body.TextTruncate = Enum.TextTruncate.None
	body.Size = UDim2.new(1, 0, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y

	local row = Instance.new("Frame")
	row.LayoutOrder = 3
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, Theme.Button.Height)
	row.Parent = dialog
	local rowList = Instance.new("UIListLayout")
	rowList.FillDirection = Enum.FillDirection.Horizontal
	rowList.Padding = UDim.new(0, Theme.Space.S)
	rowList.SortOrder = Enum.SortOrder.LayoutOrder
	rowList.Parent = row

	local scale = Instance.new("UIScale")
	scale.Scale = 0.9
	scale.Parent = dialog
	TweenService:Create(scale, TweenInfo.new(Theme.Anim.Normal, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		tween(overlay, { BackgroundTransparency = 1 }, Theme.Anim.Fast)
		tween(scale, { Scale = 0.9 }, Theme.Anim.Fast)
		task.delay(Theme.Anim.Fast + 0.02, function()
			gui:Destroy()
		end)
	end

	UIKit.Button(row, {
		Name = "Cancel",
		Text = props.CancelText or "Cancel",
		Variant = "Neutral",
		LayoutOrder = 1,
		Size = UDim2.new(0.5, -Theme.Space.S / 2, 1, 0),
		OnClick = function()
			close()
			if props.OnCancel then
				props.OnCancel()
			end
		end,
	})
	UIKit.Button(row, {
		Name = "Confirm",
		Text = props.ConfirmText or "Confirm",
		Variant = props.Variant or "Primary",
		LayoutOrder = 2,
		Size = UDim2.new(0.5, -Theme.Space.S / 2, 1, 0),
		OnClick = function()
			close()
			if props.OnConfirm then
				props.OnConfirm()
			end
		end,
	})
	return close
end

return UIKit
