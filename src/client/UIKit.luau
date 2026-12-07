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
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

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
	UIKit.AddDepth(button) -- change8: halka gradient
	if UserInputService.TouchEnabled and not button:FindFirstChild("TouchMin") then
		local min = Instance.new("UISizeConstraint") -- phone par kam se kam 44px touch area
		min.Name = "TouchMin"
		min.MinSize = Vector2.new(Theme.Button.MinTouch, Theme.Button.MinTouch)
		min.Parent = button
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
	if panel.Size.X.Offset > 0 and panel.Size.Y.Offset > 0 then
		UIKit.Fit(panel, panel.Size.X.Offset, panel.Size.Y.Offset) -- change8: phone par chhota
	end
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

-- text string ya function (jo string lautaye). Mouse: hover. Touch: LongPress (0.4s dabaye rakho). Screen ke andar clamp hota hai.
function UIKit.Tooltip(target, text)
	ensureTooltip()
	local token = 0
	local function show()
		tooltipLabel.Text = if type(text) == "function" then text() else text
		tooltipLabel.Position = UDim2.fromOffset(target.AbsolutePosition.X, target.AbsolutePosition.Y - 6)
		tooltipLabel.Visible = true
		task.defer(function()
			local view = workspace.CurrentCamera.ViewportSize
			local x = math.clamp(target.AbsolutePosition.X, 6, math.max(6, view.X - tooltipLabel.AbsoluteSize.X - 6))
			local y = math.max(tooltipLabel.AbsoluteSize.Y + 6, target.AbsolutePosition.Y - 6)
			tooltipLabel.Position = UDim2.fromOffset(x, y)
		end)
	end
	local function hide()
		token += 1
		tooltipLabel.Visible = false
	end
	target.MouseEnter:Connect(show)
	target.MouseLeave:Connect(hide)
	target.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			token += 1
			local mine = token
			task.delay(0.4, function() -- LongPress
				if token == mine then
					show()
					task.delay(2.5, function()
						if token == mine then
							hide()
						end
					end)
				end
			end)
		end
	end)
	target.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			token += 1
			task.delay(1.5, function()
				if tooltipLabel.Visible then
					hide()
				end
			end)
		end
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

	if not props.HideCancel then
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
	end
	UIKit.Button(row, {
		Name = "Confirm",
		Text = props.ConfirmText or "Confirm",
		Variant = props.Variant or "Primary",
		LayoutOrder = 2,
		Size = if props.HideCancel then UDim2.fromScale(1, 1) else UDim2.new(0.5, -Theme.Space.S / 2, 1, 0),
		OnClick = function()
			close()
			if props.OnConfirm then
				props.OnConfirm()
			end
		end,
	})
	return close
end


-- ================================================================ change8: UI Design System v2
-- Naye components: Input, Slider, Dropdown, Tabs, ItemCard, CostButton, SetLocked, Alert, Fit, AddDepth.
-- Halka upar-se-neeche gradient: button / card ko flat nahi lagne deta (depth)
function UIKit.AddDepth(inst)
	if inst:FindFirstChild("DepthGradient") then
		return
	end
	local g = Instance.new("UIGradient")
	g.Name = "DepthGradient"
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(215, 215, 215))
	g.Parent = inst
end

-- Panel ko screen ke hisaab se chhota karo (phone / tablet). MenuBar jin panels me UIScale dekhta hai unhe chhodta hai.
function UIKit.Fit(panel, width: number, height: number, bottomReserve: number?)
	local scale = panel:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = panel
	end
	local camera = workspace.CurrentCamera
	local function fit()
		local view = camera.ViewportSize
		scale.Scale = math.clamp(math.min((view.X - 24) / width, (view.Y - (bottomReserve or 130)) / height), 0.5, 1)
	end
	fit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return scale
end

-- ---------------------------------------------------------------- Input field
-- props: Placeholder, Text, Size, LayoutOrder, Numeric (sirf digits), MaxLength,
--        Validate(text) -> (ok: boolean, message: string?), OnChanged(text), OnSubmit(text)
-- Returns { Box, Frame, Get(), Set(text), SetState("normal" | "error" | "success", message) }
function UIKit.Input(parent, props)
	props = props or {}
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Input"
	frame.Size = props.Size or UDim2.new(1, 0, 0, Theme.Button.Height + 16)
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = props.LayoutOrder or 0
	frame.Parent = parent

	local box = Instance.new("TextBox")
	box.Name = "Box"
	box.Size = UDim2.new(1, 0, 0, Theme.Button.Height)
	box.BackgroundColor3 = Theme.Colors.Track
	box.TextColor3 = Theme.Colors.Text
	box.PlaceholderColor3 = Theme.Colors.DisabledText
	box.PlaceholderText = props.Placeholder or ""
	box.Text = props.Text or ""
	box.Font = Theme.Type.Body.Font
	box.TextSize = Theme.Type.Body.Size
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.Parent = frame
	corner(box, Theme.Radii.Md)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, Theme.Space.M), UDim.new(0, Theme.Space.M)
	pad.Parent = box
	local border = stroke(box, Theme.Colors.Border, 1, 0.3)

	local note = UIKit.Text(frame, "", "Small", Theme.Colors.Muted)
	note.Position = UDim2.fromOffset(2, Theme.Button.Height + 2)
	note.Size = UDim2.new(1, -4, 0, 14)

	local api = { Box = box, Frame = frame }
	local state = "normal"

	function api.SetState(kind: string, message: string?)
		state = kind
		local color = Theme.Colors.Border
		local textColor = Theme.Colors.Muted
		if kind == "error" then
			color, textColor = Theme.Colors.Error, Theme.Colors.Error
		elseif kind == "success" then
			color, textColor = Theme.Colors.Success, Theme.Colors.Success
		elseif kind == "focus" then
			color = Theme.Colors.Primary
		end
		tween(border, { Color = color, Thickness = if kind == "normal" then 1 else 2, Transparency = if kind == "normal" then 0.3 else 0 }, Theme.Anim.Fast)
		note.Text = message or ""
		note.TextColor3 = textColor
	end

	local function validate()
		if props.Validate then
			local ok, message = props.Validate(box.Text)
			if box.Text == "" then
				api.SetState("normal", nil)
			elseif ok then
				api.SetState("success", message or "Looks good")
			else
				api.SetState("error", message or "Invalid")
			end
			return ok
		end
		return true
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if props.Numeric then
			local cleaned = string.gsub(box.Text, "%D", "")
			if cleaned ~= box.Text then
				box.Text = cleaned
				return
			end
		end
		if props.MaxLength and #box.Text > props.MaxLength then
			box.Text = string.sub(box.Text, 1, props.MaxLength)
			return
		end
		validate()
		if props.OnChanged then
			props.OnChanged(box.Text)
		end
	end)
	box.Focused:Connect(function()
		if state == "normal" then
			api.SetState("focus", note.Text)
		end
	end)
	box.FocusLost:Connect(function(enterPressed)
		if state == "focus" then
			api.SetState("normal", nil)
		end
		if enterPressed and props.OnSubmit and validate() then
			props.OnSubmit(box.Text)
		end
	end)

	function api.Get()
		return box.Text
	end
	function api.Set(text: string)
		box.Text = text
	end
	return api
end

-- ---------------------------------------------------------------- Slider
-- props: Min, Max, Step, Value, Width, Format(value) -> string, OnChanged(value)
-- Touch area 44px unchi hai. Returns { Frame, Get(), Set(value, silent) }
function UIKit.Slider(parent, props)
	props = props or {}
	local min, max, step = props.Min or 0, props.Max or 100, props.Step or 1
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Slider"
	frame.Size = props.Size or UDim2.new(1, 0, 0, Theme.Button.MinTouch)
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = props.LayoutOrder or 0
	frame.Parent = parent

	local valueLabel = UIKit.Text(frame, "", "Sub", Theme.Colors.Accent)
	valueLabel.AnchorPoint = Vector2.new(1, 0.5)
	valueLabel.Position = UDim2.new(1, 0, 0.5, 0)
	valueLabel.Size = UDim2.fromOffset(52, 20)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right

	local track = Instance.new("TextButton") -- TextButton taake touch / click pakda ja sake
	track.Name = "NoPolish"
	track.Text = ""
	track.AutoButtonColor = false
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.new(0, 0, 0.5, 0)
	track.Size = UDim2.new(1, -60, 0, 10)
	track.BackgroundColor3 = Theme.Colors.Track
	track.Parent = frame
	corner(track, Theme.Radii.Pill)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.Colors.Primary
	fill.BorderSizePixel = 0
	fill.Parent = track
	corner(fill, Theme.Radii.Pill)

	local handle = Instance.new("Frame")
	handle.AnchorPoint = Vector2.new(0.5, 0.5)
	handle.Size = UDim2.fromOffset(22, 22)
	handle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	handle.Parent = track
	corner(handle, Theme.Radii.Pill)
	stroke(handle, Theme.Colors.Primary, 2, 0)

	local value = math.clamp(props.Value or min, min, max)
	local api = { Frame = frame }

	local function render(animate: boolean)
		local ratio = if max > min then (value - min) / (max - min) else 0
		local fmt = if props.Format then props.Format(value) else tostring(value)
		valueLabel.Text = fmt
		if animate then
			tween(fill, { Size = UDim2.fromScale(ratio, 1) }, Theme.Anim.Fast)
			tween(handle, { Position = UDim2.fromScale(ratio, 0.5) }, Theme.Anim.Fast)
		else
			fill.Size = UDim2.fromScale(ratio, 1)
			handle.Position = UDim2.fromScale(ratio, 0.5)
		end
	end

	local function setFromX(x: number)
		local ratio = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local raw = min + ratio * (max - min)
		local snapped = math.clamp(math.floor(raw / step + 0.5) * step, min, max)
		if snapped ~= value then
			value = snapped
			render(false)
			if props.OnChanged then
				props.OnChanged(value)
			end
		end
	end

	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	function api.Get()
		return value
	end
	function api.Set(v: number, silent: boolean?)
		value = math.clamp(v, min, max)
		render(true)
		if not silent and props.OnChanged then
			props.OnChanged(value)
		end
	end
	render(false)
	return api
end

-- ---------------------------------------------------------------- Dropdown
-- props: Options = { "A", "B" }, Value, Size, OnChanged(option)
-- Menu ScreenGui ke upar overlay hota hai (scroll frame me clip nahi hota). Returns { Button, Get(), Set(option) }
function UIKit.Dropdown(parent, props)
	props = props or {}
	local options = props.Options or {}
	local current = props.Value or options[1]
	local button = Instance.new("TextButton")
	button.Name = props.Name or "Dropdown"
	button.AutoButtonColor = false
	button.Size = props.Size or UDim2.new(1, 0, 0, Theme.Button.Height)
	button.LayoutOrder = props.LayoutOrder or 0
	button.BackgroundColor3 = Theme.Colors.Track
	button.TextColor3 = Theme.Colors.Text
	button.Font = Theme.Type.Body.Font
	button.TextSize = Theme.Type.Body.Size
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.Parent = parent
	corner(button, Theme.Radii.Md)
	stroke(button, Theme.Colors.Border, 1, 0.3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, Theme.Space.M), UDim.new(0, 28)
	pad.Parent = button
	local arrow = UIKit.Text(button, "v", "Sub", Theme.Colors.Muted)
	arrow.AnchorPoint = Vector2.new(1, 0.5)
	arrow.Position = UDim2.new(1, 22, 0.5, 0)
	arrow.Size = UDim2.fromOffset(16, 16)

	local api = { Button = button }
	local menu = nil

	local function render()
		button.Text = tostring(current or "Select")
	end

	local function closeMenu()
		if not menu then
			return
		end
		local m = menu
		menu = nil
		Sfx.Play("Close")
		tween(arrow, { Rotation = 0 }, Theme.Anim.Fast)
		local s = m:FindFirstChildOfClass("UIScale")
		if s then
			tween(s, { Scale = 0.92 }, Theme.Anim.Fast)
		end
		tween(m, { BackgroundTransparency = 1 }, Theme.Anim.Fast)
		task.delay(Theme.Anim.Fast + 0.02, function()
			m:Destroy()
		end)
	end

	local function openMenu()
		local gui = button:FindFirstAncestorOfClass("ScreenGui")
		if not gui then
			return
		end
		Sfx.Play("Open")
		local inset = if gui.IgnoreGuiInset then Vector2.zero else GuiService:GetGuiInset()
		local rowHeight = Theme.Button.MinTouch
		local visibleRows = math.min(#options, 5)
		menu = Instance.new("Frame")
		menu.Name = "DropdownMenu"
		menu.BackgroundColor3 = Theme.Colors.Surface
		menu.Position = UDim2.fromOffset(button.AbsolutePosition.X, button.AbsolutePosition.Y + button.AbsoluteSize.Y + 4 - inset.Y)
		menu.Size = UDim2.fromOffset(button.AbsoluteSize.X, visibleRows * rowHeight + 8)
		menu.ZIndex = 50
		menu.Parent = gui
		corner(menu, Theme.Radii.Md)
		stroke(menu, Theme.Colors.Border, 1, 0.2)
		local s = Instance.new("UIScale")
		s.Scale = 0.92
		s.Parent = menu
		tween(s, { Scale = 1 }, Theme.Anim.Fast)
		tween(arrow, { Rotation = 180 }, Theme.Anim.Fast)

		local list = Instance.new("ScrollingFrame")
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Size = UDim2.new(1, -8, 1, -8)
		list.Position = UDim2.fromOffset(4, 4)
		list.CanvasSize = UDim2.fromOffset(0, #options * rowHeight)
		list.ScrollBarThickness = 4
		list.ZIndex = 51
		list.Parent = menu
		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = list
		for i, option in options do
			local item = Instance.new("TextButton")
			item.Name = "NoPolish"
			item.LayoutOrder = i
			item.AutoButtonColor = false
			item.Size = UDim2.new(1, 0, 0, rowHeight)
			item.BackgroundColor3 = Theme.Colors.SurfaceAlt
			item.BackgroundTransparency = if option == current then 0 else 1
			item.Text = tostring(option)
			item.TextColor3 = if option == current then Theme.Colors.Primary else Theme.Colors.Text
			item.Font = Theme.Type.Body.Font
			item.TextSize = Theme.Type.Body.Size
			item.ZIndex = 52
			item.Parent = list
			corner(item, Theme.Radii.Sm)
			item.MouseEnter:Connect(function()
				if option ~= current then
					tween(item, { BackgroundTransparency = 0.6 }, Theme.Anim.Fast)
				end
			end)
			item.MouseLeave:Connect(function()
				if option ~= current then
					tween(item, { BackgroundTransparency = 1 }, Theme.Anim.Fast)
				end
			end)
			item.Activated:Connect(function()
				Sfx.Play("Click")
				api.Set(option)
			end)
		end
	end

	function api.Get()
		return current
	end
	function api.Set(option, silent: boolean?)
		current = option
		render()
		closeMenu()
		if not silent and props.OnChanged then
			props.OnChanged(option)
		end
	end

	button.Activated:Connect(function()
		if menu then
			closeMenu()
		else
			openMenu()
		end
	end)
	render()
	return api
end

-- ---------------------------------------------------------------- Tabs
-- props: Tabs = { { Id = "a", Text = "Daily", Badge = false } }, Active, Height, OnChanged(id)
-- Returns { Frame, SetActive(id), SetBadge(id, on) }
function UIKit.Tabs(parent, props)
	props = props or {}
	local tabs = props.Tabs or {}
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Tabs"
	frame.Size = props.Size or UDim2.new(1, 0, 0, props.Height or Theme.Button.HeightCompact)
	frame.BackgroundColor3 = Theme.Colors.Track
	frame.LayoutOrder = props.LayoutOrder or 0
	frame.Parent = parent
	corner(frame, Theme.Radii.Md)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	local api = { Frame = frame }
	local items = {}
	local active = props.Active or (tabs[1] and tabs[1].Id)

	local function render(animate: boolean)
		for id, item in items do
			local on = id == active
			local goal = { BackgroundTransparency = if on then 0 else 1, TextColor3 = if on then Theme.Colors.Text else Theme.Colors.Muted }
			if animate then
				tween(item.button, goal, Theme.Anim.Fast)
			else
				item.button.BackgroundTransparency = goal.BackgroundTransparency
				item.button.TextColor3 = goal.TextColor3
			end
			item.button.Font = if on then Theme.Font.Bold else Theme.Font.Regular
		end
	end

	for i, def in tabs do
		local b = Instance.new("TextButton")
		b.Name = "Tab_" .. def.Id
		b.LayoutOrder = i
		b.AutoButtonColor = false
		b.Size = UDim2.new(1 / #tabs, 0, 1, 0)
		b.BackgroundColor3 = Theme.Colors.Primary
		b.Text = def.Text
		b.TextSize = Theme.Type.Button.Size
		b.TextWrapped = true
		b.Parent = frame
		corner(b, Theme.Radii.Md)

		local badge = Instance.new("Frame") -- "naya / available" ka laal nuqta
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -4, 0, 4)
		badge.Size = UDim2.fromOffset(8, 8)
		badge.BackgroundColor3 = Theme.Colors.Error
		badge.Visible = def.Badge == true
		badge.Parent = b
		corner(badge, Theme.Radii.Pill)

		items[def.Id] = { button = b, badge = badge }
		b.Activated:Connect(function()
			if active ~= def.Id then
				api.SetActive(def.Id)
			end
		end)
	end

	function api.SetActive(id: string, silent: boolean?)
		active = id
		render(true)
		if not silent then
			Sfx.Play("Tab")
			if props.OnChanged then
				props.OnChanged(id)
			end
		end
	end
	function api.SetBadge(id: string, on: boolean)
		if items[id] then
			items[id].badge.Visible = on
		end
	end
	function api.Get()
		return active
	end
	render(false)
	return api
end

-- ---------------------------------------------------------------- Locked
-- Card ko lock karo: lock icon + requirement likha hua. reason = nil to unlock.
-- Button par: UIKit.SetLocked(button, "Reach level 5") -> "Locked", disabled, click par wajah.
function UIKit.SetLocked(target, requirement: string?)
	if target:IsA("TextButton") then
		if requirement then
			if not target:GetAttribute("LockedBackupText") then
				target:SetAttribute("LockedBackupText", target.Text)
			end
			target.Text = "Locked"
			UIKit.SetEnabled(target, false, requirement)
		else
			local backup = target:GetAttribute("LockedBackupText")
			if backup then
				target.Text = backup
				target:SetAttribute("LockedBackupText", nil)
			end
			UIKit.SetEnabled(target, true)
		end
		return
	end
	local overlay = target:FindFirstChild("LockOverlay")
	if not requirement then
		if overlay then
			overlay:Destroy()
		end
		return
	end
	if not overlay then
		overlay = Instance.new("Frame")
		overlay.Name = "LockOverlay"
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = Color3.new(0, 0, 0)
		overlay.BackgroundTransparency = 0.45
		overlay.ZIndex = 20
		overlay.Active = true
		overlay.Parent = target
		corner(overlay, Theme.Radii.Lg)
		local text = UIKit.Text(overlay, "", "Sub", Theme.Colors.Text)
		text.Name = "Requirement"
		text.Size = UDim2.fromScale(1, 1)
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.TextWrapped = true
		text.ZIndex = 21
	end
	overlay.Requirement.Text = "[Locked]\n" .. requirement
end

-- ---------------------------------------------------------------- Cost button (upgrade / buy)
-- Naam, kharcha aur balance saaf dikhata hai. Afford na ho to disabled + wajah ("Need 120 more coins").
-- props: Label ("Buy", "Upgrade"), Variant, Currency ("coins"), Size, OnClick
-- Returns button. Balance badalne par UIKit.UpdateCost(button, cost, balance, maxed) bulao.
function UIKit.CostButton(parent, props)
	props = props or {}
	local button = UIKit.Button(parent, {
		Name = props.Name or "CostButton",
		Text = props.Label or "Buy",
		Variant = props.Variant or "Upgrade",
		Size = props.Size or UDim2.fromOffset(92, 56),
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		LayoutOrder = props.LayoutOrder,
		OnClick = props.OnClick,
	})
	button:SetAttribute("CostLabel", props.Label or "Buy")
	button:SetAttribute("CostCurrency", props.Currency or "coins")
	button:SetAttribute("CostVariant", props.Variant or "Upgrade")
	return button
end

function UIKit.UpdateCost(button, cost: number, balance: number, maxed: boolean?)
	local label = button:GetAttribute("CostLabel") or "Buy"
	local currency = button:GetAttribute("CostCurrency") or "coins"
	if maxed then
		button.Text = "MAX"
		UIKit.SetEnabled(button, false, "Already at max level")
	elseif balance >= cost then
		button.Text = `{label}\n{cost}`
		UIKit.SetEnabled(button, true)
	else
		button.Text = `Need\n{cost}`
		UIKit.SetEnabled(button, false, `Need {cost - balance} more {currency} (you have {balance})`)
	end
end

-- ---------------------------------------------------------------- Item card (inventory / equipment)
-- props: Name, Rarity, Level, MaxLevel, Equipped, Locked (requirement text), Stats (text), Size, LayoutOrder, OnClick
-- Returns card. UIKit.SetSelected(card, true) se selection dikhta hai.
function UIKit.ItemCard(parent, props)
	props = props or {}
	local card = UIKit.Card(parent, { Name = props.Name or "ItemCard", Size = props.Size or UDim2.fromOffset(150, 120), LayoutOrder = props.LayoutOrder })
	local rarityColor = UIKit.RarityColor(props.Rarity or "Common")
	local s = card:FindFirstChild("CardStroke")
	if s then
		s.Color = rarityColor
		s.Transparency = 0.2
	end
	UIKit.AddDepth(card)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, Theme.Space.S), UDim.new(0, Theme.Space.S)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, Theme.Space.S), UDim.new(0, Theme.Space.S)
	pad.Parent = card

	local name = UIKit.Text(card, props.ItemName or props.Name or "Item", "Item")
	name.Size = UDim2.new(1, 0, 0, 20)

	local badge = UIKit.RarityBadge(card, props.Rarity or "Common")
	badge.Position = UDim2.fromOffset(0, 24)

	if props.Level then
		local lv = UIKit.Text(card, props.MaxLevel and `Lv {props.Level}/{props.MaxLevel}` or `Lv {props.Level}`, "Level", Theme.Colors.Accent)
		lv.AnchorPoint = Vector2.new(1, 0)
		lv.Position = UDim2.new(1, 0, 0, 24)
		lv.Size = UDim2.fromOffset(70, 16)
		lv.TextXAlignment = Enum.TextXAlignment.Right
	end

	local stats = UIKit.Text(card, props.Stats or "", "Desc", Theme.Colors.Muted)
	stats.Position = UDim2.fromOffset(0, 48)
	stats.Size = UDim2.new(1, 0, 0, 40)
	stats.TextWrapped = true
	stats.TextYAlignment = Enum.TextYAlignment.Top

	if props.Equipped then
		local eq = UIKit.Text(card, "Equipped", "Small", Theme.Colors.Success)
		eq.AnchorPoint = Vector2.new(0, 1)
		eq.Position = UDim2.fromScale(0, 1)
		eq.Size = UDim2.new(1, 0, 0, 14)
		eq.Font = Theme.Font.Bold
	end

	if props.Locked then
		UIKit.SetLocked(card, props.Locked)
	end

	if props.OnClick then
		local hit = Instance.new("TextButton")
		hit.Name = "NoPolish"
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 5
		hit.Parent = card
		hit.Activated:Connect(function()
			Sfx.Play("Click")
			props.OnClick()
		end)
		hit.MouseEnter:Connect(function()
			if s then
				tween(s, { Thickness = 2, Transparency = 0 }, Theme.Anim.Fast)
			end
		end)
		hit.MouseLeave:Connect(function()
			if s then
				tween(s, { Thickness = 1, Transparency = 0.2 }, Theme.Anim.Fast)
			end
		end)
	end
	return card
end

-- ---------------------------------------------------------------- Alert (sirf OK)
-- props: Title, Body, ButtonText, Variant, OnClose
function UIKit.Alert(props)
	props = props or {}
	return UIKit.Confirm({
		Title = props.Title or "Notice",
		Body = props.Body or "",
		ConfirmText = props.ButtonText or "OK",
		Variant = props.Variant or "Primary",
		HideCancel = true,
		OnConfirm = props.OnClose,
	})
end

return UIKit
