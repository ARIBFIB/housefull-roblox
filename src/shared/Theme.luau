--!nonstrict
-- Theme (change20): poore game ke common colors aur fonts. Nayi UIs yahin se lein.
local Theme = {
	Colors = {
		Panel = Color3.fromRGB(28, 30, 38),
		PanelAlt = Color3.fromRGB(40, 43, 54),
		Text = Color3.fromRGB(255, 255, 255),
		Muted = Color3.fromRGB(170, 175, 190),
		Accent = Color3.fromRGB(255, 190, 50),
		Good = Color3.fromRGB(120, 230, 140),
		Bad = Color3.fromRGB(255, 120, 120),
		Neutral = Color3.fromRGB(200, 205, 215),
	},
	Font = {
		Bold = Enum.Font.GothamBold,
		Regular = Enum.Font.Gotham,
		Black = Enum.Font.GothamBlack,
	},
	Radius = 10,
}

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

-- change8: design system v2 tokens (purane keys waise hi)
Theme.Colors.Info = Theme.Colors.Primary
Theme.Colors.Background = Color3.fromRGB(18, 19, 26)
Theme.Colors.Overlay = Color3.fromRGB(0, 0, 0) -- modal ke peeche (transparency 0.45)
Theme.Colors.Focus = Theme.Colors.Primary
Theme.Icon = { Sm = 16, Md = 24, Lg = 32 }
Theme.PanelSize = { Small = Vector2.new(340, 300), Medium = Vector2.new(420, 500), Large = Vector2.new(520, 560) }
Theme.Breakpoint = { Compact = 700 } -- is se kam chowdai = phone
Theme.Anim.Toast = 3 -- toast kitni der dikhe (seconds)

return Theme
