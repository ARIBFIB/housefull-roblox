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
Ho chuke: Upgrades, Settings, Shop, Skills, Missions, Facilities. Baaki: Gear, Bank, Store. Har module me ek-do screens, taake risk kam rahe.
