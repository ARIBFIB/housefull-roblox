<#
 change8.ps1 - Housefull : UI Design System v2 (Module 46)
 Project folder se run karo (change7 = UI Design System ke baad):
   .\change8.ps1            (dobara chalane par kuch nahi badalta)
   .\change8.ps1 -Force     (sirf naye / poori likhi jane wali files dobara likhne ke liye)

 change7 ne buniyad rakhi thi (Theme tokens, Button, Card, Panel, ProgressBar, Toggle, Tooltip, Confirm).
 Ye module UI spec ke BAAKI components jodta hai, aur 2 screens (Upgrades, Settings) ko naye design system par le aata hai.

 Module-wise kya aata hai:
   1. Theme         Info / Background / Overlay colors, Icon sizes, Panel sizes, Breakpoint, Toast time (purane keys waise hi)
   2. Sfx           Naye sounds: Toggle, Tab, Open, Close. Volume ab "SfxVolume" attribute (0..1) ko maanta hai
   3. UIKit core    Button par halka gradient (depth), touch device par kam se kam 44px; Panel phone par khud chhota hota hai (UIScale);
                    Tooltip ab touch par long-press se bhi chalta hai aur screen ke andar rehta hai; Confirm me HideCancel
   4. UIKit naye    Input (focus / error / success), Slider (touch friendly), Dropdown (animated), Tabs (badge dot),
                    ItemCard (rarity, level, equipped, lock), SetLocked (lock + requirement), CostButton / UpdateCost
                    (naam, kharcha, balance, wajah), Alert, AddDepth, Fit
   5. Toast         4 style: success / warning / error / info (icon + rang), slide-in animation. Purana Toast.Show(text) waise hi chalta hai.
                    Naye: Toast.Success / Warning / Error / Info
   6. Upgrades      UpgradeUI.luau dobara: UIKit Panel + Card + ProgressBar + CostButton ("Need 120 more coins (you have 380)")
   7. Settings      SettingsUI.luau dobara: UIKit Toggle + Volume Slider
   8. Docs          docs/UI_DESIGN_SYSTEM.md (naye components), Config 0.44.0, GAME_DESIGN roadmap

 Patch / overwrite hone wali files: Theme.luau, Sfx.luau, UIKit.luau, Toast.luau (sab sirf jodte / chhote badalte hain),
 UpgradeUI.luau + SettingsUI.luau (poori nayi, sirf agar purani wali hon), Config.luau, docs. Koi _backup folder nahi banta.

 Testing: Upgrades kholo: "Need 500" button dabao -> toast me "Need 120 more coins (you have 380)". Settings: switch aur volume slider.
 Phone emulator (Studio > Test > Device) me panel chhota ho kar screen me aata hai.
#>
param([switch]$Force)

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

function Normalize([string]$s) { return $s.Replace("`r`n", "`n") }

# Naya file likhta hai. Pehle se maujood aur same ho to kuch nahi. Alag ho (aap ne badla ho) to chhorta hai, -Force se likhta hai.
function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    if ((Test-Path $full) -and -not $Force) {
        $old = Normalize ([System.IO.File]::ReadAllText($full))
        if ($old -ceq $new) { Info "Already up to date: $RelPath"; return }
        Warn "$RelPath pehle se hai aur alag hai (aap ne badla hoga). Rakha. Naya likhne ke liye -Force lagao."
        return
    }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

# Maujooda file ko naye content se badalta hai (BINA backup ke), sirf agar purani file me $OldMarker mile
# aur naye content ka $NewMarker abhi na ho. Aap ne file apni marzi se badli ho to chhod deta hai.
function Replace-IfOld([string]$RelPath, [string]$Content, [string]$OldMarker, [string]$NewMarker) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $old = Normalize ([System.IO.File]::ReadAllText($full))
    if ($old.Contains($NewMarker)) { Info "Already up to date: $RelPath"; return }
    if (-not $old.Contains($OldMarker)) { Warn "$RelPath badli hui lagti hai (purana marker nahi mila). Chhoda. Zaroorat ho to -Force ke bina haath se badlo."; return }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Rewrote: $RelPath"
}

# Ek file me kai (old -> new) badlaav. Har badlaav ke liye:
#   - agar Done (nishani) pehle se file me hai -> skip (idempotent)
#   - agar old ek hi baar nahi mila -> WARN (file badal chuki hogi)
function Patch-ProjectFile([string]$RelPath, $Edits) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = (Normalize ([System.IO.File]::ReadAllText($full)))
    $changed = $false
    foreach ($e in $Edits) {
        $old = Normalize $e.Old
        $new = Normalize $e.New
        if ($text.Contains((Normalize $e.Done))) { continue }
        $first = $text.IndexOf($old)
        if ($first -lt 0) { Warn "[$RelPath] anchor nahi mila (skip): $($e.Label)"; continue }
        if ($text.IndexOf($old, $first + 1) -ge 0) { Warn "[$RelPath] anchor kai baar mila (skip): $($e.Label)"; continue }
        $text = $text.Substring(0, $first) + $new + $text.Substring($first + $old.Length)
        $changed = $true
    }
    if ($changed) {
        [System.IO.File]::WriteAllText($full, $text, $Utf8NoBom)
        Ok "Patched: $RelPath"
    } else {
        Info "Already up to date: $RelPath"
    }
}

# ---- Pehle check ----
foreach ($need in 'src/shared/Theme.luau','src/shared/Config.luau','src/client/Sfx.luau','src/client/UIKit.luau','src/client/Toast.luau','src/client/UpgradeUI.luau','src/client/SettingsUI.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Ye script Housefull project folder se chalao. Ab ruk raha hoon."
        return
    }
}
$kit = [System.IO.File]::ReadAllText((Join-Path $Root 'src/client/UIKit.luau'))
if (-not $kit.Contains('function UIKit.Confirm')) {
    Warn "change7.ps1 (UI Design System) abhi tak nahi laga. Pehle change7.ps1 chalao, phir ye script. Ab ruk raha hoon."
    return
}

# =====================================================================
# 1) Theme tokens
# =====================================================================
$themeAdd = @'

-- change8: design system v2 tokens (purane keys waise hi)
Theme.Colors.Info = Theme.Colors.Primary
Theme.Colors.Background = Color3.fromRGB(18, 19, 26)
Theme.Colors.Overlay = Color3.fromRGB(0, 0, 0) -- modal ke peeche (transparency 0.45)
Theme.Colors.Focus = Theme.Colors.Primary
Theme.Icon = { Sm = 16, Md = 24, Lg = 32 }
Theme.PanelSize = { Small = Vector2.new(340, 300), Medium = Vector2.new(420, 500), Large = Vector2.new(520, 560) }
Theme.Breakpoint = { Compact = 700 } -- is se kam chowdai = phone
Theme.Anim.Toast = 3 -- toast kitni der dikhe (seconds)
'@
$themeText = [System.IO.File]::ReadAllText((Join-Path $Root 'src/shared/Theme.luau'))
if ($themeText.Contains('Theme.PanelSize')) {
    Info 'Already up to date: src/shared/Theme.luau'
} elseif ($themeText.TrimEnd().EndsWith('return Theme')) {
    $trimmed = (Normalize $themeText).TrimEnd()
    $trimmed = $trimmed.Substring(0, $trimmed.Length - 'return Theme'.Length).TrimEnd()
    [System.IO.File]::WriteAllText((Join-Path $Root 'src/shared/Theme.luau'), $trimmed + "`n" + (Normalize $themeAdd).TrimEnd() + "`n`nreturn Theme`n", $Utf8NoBom)
    Ok 'Patched: src/shared/Theme.luau'
} else {
    Warn 'Theme.luau ke end me "return Theme" nahi mila (skip).'
}

# =====================================================================
# 2) Sfx: naye sounds + volume
# =====================================================================
Patch-ProjectFile 'src/client/Sfx.luau' @(
    @{ Label = 'new sound names'
       Old = "`tDisabled = { id = CLICK, volume = 0.22, pitch = 0.6 },"
       New = "`tDisabled = { id = CLICK, volume = 0.22, pitch = 0.6 },`n`t-- change8`n`tToggle = { id = CLICK, volume = 0.3, pitch = 1.35 },`n`tTab = { id = CLICK, volume = 0.3, pitch = 1.15 },`n`tOpen = { id = CLICK, volume = 0.25, pitch = 1.4 },`n`tClose = { id = CLICK, volume = 0.25, pitch = 0.9 },"
       Done = 'Toggle = { id = CLICK' }
    @{ Label = 'volume attribute'
       Old = "`tsound.Volume = def.volume`n"
       New = "`tlocal userVolume = Players.LocalPlayer:GetAttribute(`"SfxVolume`") -- Settings slider (0..1)`n`tsound.Volume = def.volume * (if type(userVolume) == `"number`" then userVolume else 1)`n"
       Done = 'userVolume' }
)

# =====================================================================
# 3 + 4) UIKit: core badlaav + naye components
# =====================================================================
Patch-ProjectFile 'src/client/UIKit.luau' @(
    @{ Label = 'services at top'
       Old = @'
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Sfx = require(script.Parent.Sfx)
'@
       New = @'
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Sfx = require(script.Parent.Sfx)
'@
       Done = 'local UserInputService = game:GetService("UserInputService")' }
    @{ Label = 'StyleButton depth + touch size'
       Old = @'
	button.TextWrapped = true
	if not button:FindFirstChildOfClass("UICorner") then
		corner(button, Theme.Radii.Md)
	end

'@
       New = @'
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

'@
       Done = 'UIKit.AddDepth(button) -- change8' }
    @{ Label = 'Panel fit'
       Old = @'
	content.Size = UDim2.new(1, -Theme.Space.M * 2, 1, -66)
	content.Parent = panel
	return panel, content
'@
       New = @'
	content.Size = UDim2.new(1, -Theme.Space.M * 2, 1, -66)
	content.Parent = panel
	if panel.Size.X.Offset > 0 and panel.Size.Y.Offset > 0 then
		UIKit.Fit(panel, panel.Size.X.Offset, panel.Size.Y.Offset) -- change8: phone par chhota
	end
	return panel, content
'@
       Done = 'UIKit.Fit(panel, panel.Size.X.Offset' }
    @{ Label = 'Confirm HideCancel'
       Old = @'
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
'@
       New = @'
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
'@
       Done = 'if not props.HideCancel then' }
    @{ Label = 'Tooltip touch'
       Old = @'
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
'@
       New = @'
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
'@
       Done = '-- LongPress' }
    @{ Label = 'append components'
       Old = @'

return UIKit
'@
       New = @'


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
'@
       Done = 'UI Design System v2' }
)

# =====================================================================
# 5) Toast: 4 style + icon + animation
# =====================================================================
Patch-ProjectFile 'src/client/Toast.luau' @(
    @{ Label = 'toast kinds'
       Old = @'
function Toast.Show(text: string)
	if not container then
		return
	end
	local kind = classify(text)
	local color = if kind == "bad" then Theme.Colors.Bad elseif kind == "good" then Theme.Colors.Good else Theme.Colors.Accent

	if kind == "bad" then
		Sfx.Play("Error")
	elseif kind == "good" then
		Sfx.Play("Reward")
	end
'@
       New = @'
-- kind: "success" | "warning" | "error" | "info" (nahi diya to text se andaza lagta hai: purana tareeka)
function Toast.Show(text: string, forced: string?)
	if not container then
		return
	end
	local kind = if forced == "success" then "good" elseif forced == "error" then "bad" elseif forced == "warning" then "warn" elseif forced == "info" then "info" else classify(text)
	local color = if kind == "bad" then Theme.Colors.Error elseif kind == "good" then Theme.Colors.Success elseif kind == "warn" then Theme.Colors.Warning else Theme.Colors.Info
	local icon = if kind == "bad" then "x" elseif kind == "good" then "+" elseif kind == "warn" then "!" else "i"

	if kind == "bad" then
		Sfx.Play("Error")
	elseif kind == "good" then
		Sfx.Play("Reward")
	elseif kind == "warn" then
		Sfx.Play("Disabled")
	end
'@
       Done = 'forced: string?' }
    @{ Label = 'toast icon'
       Old = @'
	bar.BorderSizePixel = 0
	bar.Parent = item

'@
       New = @'
	bar.BorderSizePixel = 0
	bar.Parent = item

	local badge = Instance.new("TextLabel") -- icon: gol rang ka nishan
	badge.Name = "Icon"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 14, 0.5, 0)
	badge.Size = UDim2.fromOffset(22, 22)
	badge.BackgroundColor3 = color
	badge.Text = icon
	badge.Font = Theme.Font.Black
	badge.TextSize = 14
	badge.TextColor3 = Theme.Colors.OnBright
	badge.Parent = item
	corner(badge, Theme.Radii.Pill)

	local pop = Instance.new("UIScale") -- slide / pop-in
	pop.Scale = 0.9
	pop.Parent = item

'@
       Done = 'badge.Name = "Icon"' }
    @{ Label = 'toast padding'
       Old = @'
	padding.PaddingLeft = UDim.new(0, 18)

'@
       New = @'
	padding.PaddingLeft = UDim.new(0, 44)

'@
       Done = 'padding.PaddingLeft = UDim.new(0, 44)' }
    @{ Label = 'toast animate'
       Old = @'
	TweenService:Create(item, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
	task.delay(SHOW_SECONDS, function()
'@
       New = @'
	TweenService:Create(item, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
	TweenService:Create(pop, TweenInfo.new(Theme.Anim.Normal, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(SHOW_SECONDS, function()
'@
       Done = 'Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }' }
    @{ Label = 'toast helpers'
       Old = @'

function Toast.Init()
'@
       New = @'

-- change8: seedhe style ke saath
function Toast.Success(text: string)
	Toast.Show(text, "success")
end
function Toast.Warning(text: string)
	Toast.Show(text, "warning")
end
function Toast.Error(text: string)
	Toast.Show(text, "error")
end
function Toast.Info(text: string)
	Toast.Show(text, "info")
end

function Toast.Init()
'@
       Done = 'function Toast.Success' }
)

# =====================================================================
# 6) Upgrades screen (UIKit par)
# =====================================================================
$upgradeUi = @'
--!nonstrict
-- UpgradeUI (change8): "Upgrades" panel, ab UIKit design system se. Sab numbers server se / shared table se aate hain.
-- Har row: naam + level, kya milega, progress bar, aur CostButton (kharcha, balance, aur na ho paye to wajah).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local UIKit = require(script.Parent.UIKit)

local UpgradeUI = {}

local ROW_HEIGHT = 92
local GAP = Theme.Space.S
local PANEL_WIDTH = 420

function UpgradeUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("UpgradeState")
	local buyRemote = remotes:WaitForChild("UpgradeBuy")
	local requestRemote = remotes:WaitForChild("UpgradeRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullUpgrades"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "UpgradesToggle", Text = "Upgrades", Variant = "Upgrade" })

	local panelHeight = 64 + #Upgrades.List * (ROW_HEIGHT + GAP) + GAP
	local panel, content = UIKit.Panel(gui, {
		Name = "UpgradePanel",
		Title = "Upgrades",
		Size = UDim2.fromOffset(PANEL_WIDTH, panelHeight),
	})

	local coinsLabel = UIKit.Text(panel, "Coins: 0", "Currency", Theme.Colors.Accent)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.Position = UDim2.new(1, -60, 0, 14)
	coinsLabel.AnchorPoint = Vector2.new(1, 0)
	coinsLabel.Size = UDim2.fromOffset(150, 24)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 1)
	list.ScrollBarThickness = 4
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local levels = {}
	local lastLevels = nil
	local rows = {}

	for i, def in Upgrades.List do
		local card = UIKit.Card(list, { Name = "Row_" .. def.Id, Height = ROW_HEIGHT, LayoutOrder = i })

		local name = UIKit.Text(card, def.Name, "Item")
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.new(1, -118, 0, 22)

		local desc = UIKit.Text(card, def.Desc, "Desc", Theme.Colors.Muted)
		desc.Position = UDim2.fromOffset(12, 28)
		desc.Size = UDim2.new(1, -118, 0, 16)

		local effect = UIKit.Text(card, "", "Sub", Theme.Colors.Success)
		effect.Position = UDim2.fromOffset(12, 46)
		effect.Size = UDim2.new(1, -118, 0, 18)

		local bar = UIKit.ProgressBar(card, { Height = 8 })
		bar.Frame.Position = UDim2.fromOffset(12, 72)
		bar.Frame.Size = UDim2.new(1, -118, 0, 8)

		local buy = UIKit.CostButton(card, {
			Name = "Buy",
			Label = "Buy",
			Variant = "Upgrade",
			Currency = "coins",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(86, 56),
			OnClick = function()
				buyRemote:FireServer(def.Id)
			end,
		})

		rows[def.Id] = { card = card, name = name, effect = effect, bar = bar, buy = buy }
	end

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	local function refresh()
		local coins = currentCoins()
		coinsLabel.Text = `Coins: {coins}`
		for _, def in Upgrades.List do
			local r = rows[def.Id]
			local level = levels[def.Id] or 0
			r.name.Text = `{def.Name}  (Level {level}/{def.Max})`
			r.bar.Set(level, def.Max, "")
			if level >= def.Max then
				r.effect.Text = `Now: {Upgrades.Text(def.Id, level)}  (MAX)`
				UIKit.UpdateCost(r.buy, 0, coins, true)
			else
				r.effect.Text = `{Upgrades.Text(def.Id, level)}  >>  {Upgrades.Text(def.Id, level + 1)}`
				UIKit.UpdateCost(r.buy, Upgrades.Cost(def.Id, level), coins, false)
			end
		end
	end

	local function flash(id)
		local r = rows[id]
		if not r then
			return
		end
		r.card.BackgroundColor3 = Theme.Colors.Success
		UIKit.Tween(r.card, { BackgroundColor3 = Theme.Colors.SurfaceAlt }, 0.6)
	end

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" or type(state.Levels) ~= "table" then
			return
		end
		levels = state.Levels
		if lastLevels then
			for _, def in Upgrades.List do
				if (levels[def.Id] or 0) > (lastLevels[def.Id] or 0) then
					flash(def.Id)
				end
			end
		end
		lastLevels = table.clone(levels)
		refresh()
	end)

	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(refresh)
		refresh()
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)

	refresh()
	requestRemote:FireServer()
end

return UpgradeUI
'@
Replace-IfOld 'src/client/UpgradeUI.luau' $upgradeUi 'local ROW_HEIGHT = 92' 'UpgradeUI (change8)'

# =====================================================================
# 7) Settings screen (UIKit Toggle + Slider)
# =====================================================================
$settingsUi = @'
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

	local rowCount = if MUSIC_ID ~= "" then 3 else 2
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
	if MUSIC_ID ~= "" then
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
'@
Replace-IfOld 'src/client/SettingsUI.luau' $settingsUi 'local function makeRow(y, text, attribute)' 'SettingsUI (change8)'

# =====================================================================
# 8) Version + docs
# =====================================================================
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = 'Version = "0.43.0"'; New = 'Version = "0.44.0"'; Done = 'Version = "0.44.0"' }
)

$docNew = @'
## Naye components (change8)
```lua
-- Input: focus / error / success border + note neeche
local input = UIKit.Input(content, { Placeholder = "Name", MaxLength = 16, Validate = function(t) return #t >= 3, "Kam se kam 3 letters" end, OnSubmit = function(t) end })
-- Slider (touch friendly), Dropdown (animated), Tabs (badge dot)
local s = UIKit.Slider(content, { Min = 0, Max = 100, Step = 5, Value = 50, Format = function(v) return v .. "%" end, OnChanged = function(v) end })
local d = UIKit.Dropdown(content, { Options = { "Newest", "Rarity", "Level" }, OnChanged = function(o) end })
local tabs = UIKit.Tabs(content, { Tabs = { { Id = "all", Text = "All" }, { Id = "new", Text = "New", Badge = true } }, OnChanged = function(id) end })
-- Item card (inventory / gear): rarity border, level, Equipped, lock
UIKit.ItemCard(content, { ItemName = "Golden Pan", Rarity = "Epic", Level = 3, MaxLevel = 10, Stats = "+12% coins", Equipped = true, OnClick = function() end })
-- Locked + cost
UIKit.SetLocked(card, "Reach level 5")              -- card par lock overlay + requirement
UIKit.SetLocked(button, "Reach level 5")            -- button "Locked" + click par wajah
UIKit.SetLocked(card, nil)                          -- unlock
local buy = UIKit.CostButton(card, { Label = "Buy", Variant = "Upgrade", OnClick = function() end })
UIKit.UpdateCost(buy, cost, coins, isMax)           -- "Need 120 more coins (you have 380)" khud banta hai
-- Toast styles
Toast.Success("Claimed!"); Toast.Warning("Almost full"); Toast.Error("Not enough coins"); Toast.Info("New event")
UIKit.Alert({ Title = "Saved", Body = "Done." })
```

## Responsive
- `UIKit.Panel` ab khud `UIKit.Fit` lagata hai (phone / tablet par UIScale 0.5 - 1). Alag panel ke liye `UIKit.Fit(panel, width, height)`.
- Touch device par har UIKit button kam se kam 44x44 hota hai (`TouchMin`).
- Tooltip: PC par hover, phone par long-press (0.4s). Screen ke andar clamp.

## Shadows
Roblox me asli drop shadow nahi hoti aur child parent ke peeche nahi ja sakta. Isliye depth ke liye halka gradient (UIKit.AddDepth), border (UIStroke), modal ke peeche dim overlay, aur press par scale (UIPolish) use hote hain.

## Agla (screens ko ek-ek karke UIKit par lana)
Ho chuke: Upgrades, Settings. Baaki: Skills, Missions, Gear, Bank, Shop, Store, Facilities. Har module me ek-do screens, taake risk kam rahe.
'@
$docRow = @'
| 38 | change8.ps1 | UI Design System v2 (Module 46): Input, Slider, Dropdown, Tabs, ItemCard, Locked states, CostButton, Alert, Toast styles (success / warning / error / info), touch + responsive fixes, Upgrades and Settings screens on UIKit |
| 39 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
Patch-ProjectFile 'docs/UI_DESIGN_SYSTEM.md' @(
    @{ Label = 'components doc'
       Old = @'
## Agla (screens ko ek-ek karke UIKit par lana)
Skills, Missions, Gear, Bank, Shop, Store, Settings, Upgrades, Facilities. Har module me ek-do screens, taake risk kam rahe.
'@
       New = $docNew
       Done = 'Naye components (change8)' }
)

Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap row'
       Old = '| 38 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |'
       New = $docRow
       Done = 'UI Design System v2 (Module 46)' }
)

Write-Host ""
Ok "change8 (UI Design System v2) tayyar. Rojo chalao: rojo serve, phir Studio me Connect."
Info "Test: Upgrades me 'Need ...' button dabao -> toast me kitne coins kam hain. Settings me switch aur Volume slider. Phone emulator me panel chhota ho kar screen me aaye."