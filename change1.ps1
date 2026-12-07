<#
 change7.ps1 - Housefull : UI Design System (Module 45)
 Project folder se run karo (change6 = More menu ke baad):
   .\change7.ps1            (dobara chalane par kuch nahi badalta)
   .\change7.ps1 -Force     (sirf naye files UIKit.luau aur docs/UI_DESIGN_SYSTEM.md dobara likhne ke liye)

 Ye UI design system ki BUNIYAD hai + poore game par turant lagne wala global polish. Har screen ko ek-ek karke
 dobara banana agle modules me hoga (neeche "Agla" dekho).

 Kya aata hai:
   1. Theme tokens       src/shared/Theme.luau me naye tokens (purane keys waise hi): Colors (Primary, Secondary, Success, Warning, Error,
                         Disabled, Premium, Border, Track...), Space scale (4/8/12/16/24), Radii, Button sizes (touch 44), Anim durations,
                         Type (11 text styles), Variants (8 button types), Rarity colors (7 tiers)
   2. UIKit              src/client/UIKit.luau: reusable components - Button (Primary / Secondary / Success / Upgrade / Premium / Danger /
                         Neutral / Icon), SetEnabled (disabled + reason), SetLoading, Flash (success / fail), Card + SetSelected,
                         Panel (title + close), ProgressBar (smooth + markers), Toggle (animated), Tooltip, Confirm modal, RarityBadge
   3. Global polish      UIPolish.luau naya: HAR purane button par (bina unki file chhue) border, hover (scale + border glow),
                         press depth, double-click guard, aur sound: Click / Claim / Purchase / Confirm / Hover
   4. Disabled states    Jis button ka text "Need..." / "MAX" / "Done" / "Locked" hai ya UIKit se Disabled hai: hover / press animation nahi,
                         "Disabled" sound, aur agar reason diya ho to toast me wajah dikhti hai
   5. Sfx names          Click, Hover, Confirm, Purchase, Claim, Unlock, Fail, Disabled (abhi sab ek hi click sound ke alag pitch/volume;
                         apne asset IDs src/client/Sfx.luau me daal sakte ho)
   6. Docs               docs/UI_DESIGN_SYSTEM.md (tokens aur UIKit ka istemal), Config version 0.43.0, GAME_DESIGN roadmap

 Patch / overwrite hone wali files: Theme.luau (sirf neeche jodta hai), Sfx.luau (8 lines jodta hai), UIPolish.luau (poori nayi, sirf agar
 purani change19 wali ho), Config.luau, docs/GAME_DESIGN.md.  Naye: UIKit.luau, docs/UI_DESIGN_SYSTEM.md.
 Koi _backup folder nahi banta.

 Testing: kisi bhi button par mouse le jao (halka bada + border chamakta hai), dabao (chhota hota hai + sound).
 "Need 500" wale button ko dabao: halka "disabled" sound, koi animation nahi. Claim / Learn / Buy par alag awaaz (pitch).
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
foreach ($need in 'src/shared/Theme.luau','src/shared/Config.luau','src/client/Sfx.luau','src/client/UIPolish.luau','src/client/Toast.luau','src/client/MenuBar.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Ye script Housefull project folder se chalao. Ab ruk raha hoon."
        return
    }
}
$menu = [System.IO.File]::ReadAllText((Join-Path $Root 'src/client/MenuBar.luau'))
if (-not $menu.Contains('local MORE = {')) {
    Warn "change6.ps1 (More menu) abhi tak nahi laga. Pehle change6.ps1 chalao, phir ye script. Ab ruk raha hoon."
    return
}

# =====================================================================
# 1) Theme tokens (purane keys waise hi; naye neeche jode jate hain)
# =====================================================================
$themeTokens = @'
-- change7: design system tokens. Purane keys (Colors.Panel, Font, Radius...) waise hi hain; nayi UIs inhi tokens se banao.
-- Rang ka rule: Primary = mukhya kaam, Success = claim / confirm, Upgrade = Accent (gold), Premium = gems / special, Danger = reset / delete.
Theme.Colors.Surface = Color3.fromRGB(28, 30, 38)
Theme.Colors.SurfaceAlt = Color3.fromRGB(40, 43, 54)
Theme.Colors.Border = Color3.fromRGB(70, 74, 92)
Theme.Colors.Track = Color3.fromRGB(24, 26, 34)
Theme.Colors.Primary = Color3.fromRGB(88, 140, 255)
Theme.Colors.Secondary = Color3.fromRGB(190, 160, 255)
Theme.Colors.Success = Theme.Colors.Good
Theme.Colors.Warning = Color3.fromRGB(255, 205, 90)
Theme.Colors.Error = Theme.Colors.Bad
Theme.Colors.Premium = Color3.fromRGB(255, 140, 200)
Theme.Colors.Disabled = Color3.fromRGB(70, 74, 86)
Theme.Colors.DisabledText = Color3.fromRGB(150, 155, 170)
Theme.Colors.OnBright = Color3.fromRGB(20, 20, 20) -- bright button par text

-- Spacing scale (padding / gap): arbitrary numbers ki jagah yahi use karo
Theme.Space = { XS = 4, S = 8, M = 12, L = 16, XL = 24 }
Theme.Radii = { Sm = 6, Md = 8, Lg = 12, Pill = 999 }
Theme.Button = { Height = 40, HeightCompact = 36, MinTouch = 44, Width = 110 }
Theme.Anim = { Fast = 0.12, Normal = 0.2, Slow = 0.35 }

-- Typography: {Font, Size}
Theme.Type = {
	Heading = { Font = Theme.Font.Black, Size = 22 },
	Section = { Font = Theme.Font.Bold, Size = 16 },
	Sub = { Font = Theme.Font.Bold, Size = 14 },
	Body = { Font = Theme.Font.Regular, Size = 14 },
	Desc = { Font = Theme.Font.Regular, Size = 12 },
	Button = { Font = Theme.Font.Bold, Size = 14 },
	Currency = { Font = Theme.Font.Black, Size = 16 },
	Item = { Font = Theme.Font.Bold, Size = 16 },
	Level = { Font = Theme.Font.Black, Size = 14 },
	Notice = { Font = Theme.Font.Bold, Size = 14 },
	Small = { Font = Theme.Font.Regular, Size = 11 },
}

-- Button variants: Bg, Text
Theme.Variants = {
	Primary = { Bg = Theme.Colors.Primary, Text = Color3.fromRGB(255, 255, 255) },
	Secondary = { Bg = Theme.Colors.Secondary, Text = Theme.Colors.OnBright },
	Success = { Bg = Theme.Colors.Success, Text = Theme.Colors.OnBright }, -- Claim, Collect, Confirm
	Upgrade = { Bg = Theme.Colors.Accent, Text = Theme.Colors.OnBright }, -- Learn, Upgrade, Evolve
	Premium = { Bg = Theme.Colors.Premium, Text = Theme.Colors.OnBright }, -- gems / special
	Danger = { Bg = Theme.Colors.Bad, Text = Theme.Colors.OnBright }, -- Reset, Delete, Close
	Neutral = { Bg = Theme.Colors.Neutral, Text = Theme.Colors.OnBright }, -- Cancel
	Icon = { Bg = Theme.Colors.SurfaceAlt, Text = Theme.Colors.Text },
}

-- Rarity colors (Equipment.Rarities ke same)
Theme.Rarity = {
	Common = Color3.fromRGB(190, 195, 205),
	Uncommon = Color3.fromRGB(110, 210, 120),
	Rare = Color3.fromRGB(90, 160, 255),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 170, 40),
	Mythic = Color3.fromRGB(255, 90, 120),
	Unique = Color3.fromRGB(80, 235, 235),
}

return Theme
'@
Patch-ProjectFile 'src/shared/Theme.luau' @(
    @{ Label = 'design tokens'
       Old = 'return Theme'
       New = $themeTokens.TrimEnd("`r","`n")
       Done = 'Theme.Variants = {' }
)

# =====================================================================
# 2) Sfx: naye sound names (abhi ek hi click sound, alag pitch / volume)
# =====================================================================
$sfxEntries = 'Error = { id = CLICK, volume = 0.4, pitch = 0.7 },' + "`n`t" +
    '-- change7: UI sounds. Apne asset IDs daalne ho to id = "rbxassetid://..." likho.' + "`n`t" +
    'Click = { id = CLICK, volume = 0.4, pitch = 1 },' + "`n`t" +
    'Hover = { id = CLICK, volume = 0.1, pitch = 1.6 },' + "`n`t" +
    'Confirm = { id = CLICK, volume = 0.45, pitch = 1.3 },' + "`n`t" +
    'Purchase = { id = CLICK, volume = 0.5, pitch = 1.45 },' + "`n`t" +
    'Claim = { id = CLICK, volume = 0.5, pitch = 1.7 },' + "`n`t" +
    'Unlock = { id = CLICK, volume = 0.5, pitch = 1.9 },' + "`n`t" +
    'Fail = { id = CLICK, volume = 0.35, pitch = 0.75 },' + "`n`t" +
    'Disabled = { id = CLICK, volume = 0.22, pitch = 0.6 },'
Patch-ProjectFile 'src/client/Sfx.luau' @(
    @{ Label = 'ui sounds'
       Old = 'Error = { id = CLICK, volume = 0.4, pitch = 0.7 },'
       New = $sfxEntries
       Done = 'Purchase = { id = CLICK' }
)

# =====================================================================
# 3) UIPolish.luau (global polish: purani files ko chhue baghair)
# =====================================================================
$uiPolish = @'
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
'@
Replace-IfOld 'src/client/UIPolish.luau' $uiPolish 'UIPolish (change19)' 'UIPolish (change7)'

# =====================================================================
# 4) src/client/UIKit.luau : reusable components
# =====================================================================
$uiKit = @'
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
'@
Write-ProjectFile 'src/client/UIKit.luau' $uiKit

# =====================================================================
# 5) docs/UI_DESIGN_SYSTEM.md
# =====================================================================
$uiDoc = @'
# Housefull - UI Design System

Ye document batata hai ke nayi screen kaise banani hai taake poora game ek jaisa dikhe.
Tokens `src/shared/Theme.luau` me hain, components `src/client/UIKit.luau` me, hover / press / sound `src/client/UIPolish.luau` me (har button par apne aap lagta hai).

## Tokens (Theme)
| Token | Kya hai |
| --- | --- |
| `Theme.Colors.*` | Surface, SurfaceAlt, Border, Track, Primary, Secondary, Success, Warning, Error, Premium, Disabled, DisabledText, OnBright (+ purane Panel, PanelAlt, Text, Muted, Accent, Good, Bad, Neutral) |
| `Theme.Space` | XS 4, S 8, M 12, L 16, XL 24 - padding / gap sirf in numbers se |
| `Theme.Radii` | Sm 6, Md 8, Lg 12, Pill 999 |
| `Theme.Button` | Height 40, HeightCompact 36, MinTouch 44, Width 110 |
| `Theme.Anim` | Fast 0.12, Normal 0.2, Slow 0.35 seconds |
| `Theme.Type` | Heading, Section, Sub, Body, Desc, Button, Currency, Item, Level, Notice, Small ({Font, Size}) |
| `Theme.Variants` | Primary, Secondary, Success, Upgrade, Premium, Danger, Neutral, Icon ({Bg, Text}) |
| `Theme.Rarity` | Common, Uncommon, Rare, Epic, Legendary, Mythic, Unique |

## Button ka matlab (rang se samajh aaye)
| Variant | Kab |
| --- | --- |
| Primary | mukhya kaam (Open, Play, Go) |
| Secondary | madad karne wala kaam |
| Success | Claim, Collect, Confirm |
| Upgrade | Learn, Upgrade, Evolve (gold) |
| Premium | gems / Robux wali cheezen |
| Danger | Reset, Delete, Close |
| Neutral | Cancel |
| Icon | chhota icon button |

## Button states
| State | Kaise |
| --- | --- |
| Default / Hover / Pressed | UIPolish: scale + border glow + sound (mouse par hover, touch par sirf press) |
| Disabled | `UIKit.SetEnabled(button, false, "Need 500 coins")`: muted rang, animation nahi, click par wajah ka toast |
| Loading | `UIKit.SetLoading(button, true)` ... `false` |
| Success / Fail | `UIKit.Flash(button, "success")` / `"fail"` |
| Locked | text me "Locked" ya "Need ..." likho: UIPolish ise disabled maanta hai. Wajah hamesha dikhao (level, coins) |

## Sounds (Sfx)
Click, Hover, Confirm, Purchase, Claim, Unlock, Fail, Disabled. Abhi sab ek hi click sound hain (alag pitch). Apne asset IDs `src/client/Sfx.luau` me.

## Nayi screen banane ka tareeka
```lua
local UIKit = require(script.Parent.UIKit)
local panel, content = UIKit.Panel(gui, { Name = "MyPanel", Title = "My Feature", Size = UDim2.fromOffset(420, 500) })
local card = UIKit.Card(content, { Height = 80 })
local bar = UIKit.ProgressBar(card, { Markers = { 0.5 } })
bar.Set(30, 100)
local claim = UIKit.Button(card, { Text = "Claim", Variant = "Success", OnClick = function() end })
UIKit.SetEnabled(claim, false, "Reach level 5 first")
```

## Agla (screens ko ek-ek karke UIKit par lana)
Skills, Missions, Gear, Bank, Shop, Store, Settings, Upgrades, Facilities. Har module me ek-do screens, taake risk kam rahe.
'@
Write-ProjectFile 'docs/UI_DESIGN_SYSTEM.md' $uiDoc

# =====================================================================
# 6) Version + docs
# =====================================================================
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = 'Version = "0.42.0"'; New = 'Version = "0.43.0"'; Done = 'Version = "0.43.0"' }
)

$docRow = '| 37 | change7.ps1 | UI Design System (Module 45): Theme tokens, UIKit components (buttons with 8 variants, disabled / loading / flash, cards, panels, progress bars, toggles, tooltips, confirm modal), global button polish (border, hover, press, sounds, disabled reasons), docs/UI_DESIGN_SYSTEM.md |' + "`n" + '| 38 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |'
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap row'
       Old = '| 37 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |'
       New = $docRow
       Done = 'UI Design System (Module 45)' }
)

Write-Host ""
Ok "change7 (UI Design System) tayyar. Rojo chalao: rojo serve, phir Studio me Connect."
Info "Test: kisi button par mouse le jao (halka bada + border), dabao (chhota + sound). 'Need ...' wale button: disabled sound, koi animation nahi."