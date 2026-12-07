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
