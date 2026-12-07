# Housefull - World Design (Module 49 onwards)

Yeh doc prompt 19 (Complete Game World Architecture) ka audit + plan hai. Har module ek changeN.ps1 hai.

## 1. Audit: change11 se pehle kya tha
| Cheez | Halat |
| --- | --- |
| Hub (Town + plots) | Maujood: jobs, coin pad, houses |
| Zones | 3 (Sunny Market, Lakeside Park, Workshop Row), sab ek hi qatar me, hard-coded builders |
| Unlock | Playtime + house level, server decide karta hai (Unlocks.luau) |
| Map | Ek flat list, region ka concept nahi, requirement sirf text |
| Fast travel | Unlock hote hi teleport (chal ke dekhna zaroori nahi) |
| NPC | 3, sirf dialogue + 1 baar coin reward |
| Hidden collectibles | 12 golden stars |
| Events | Weekend Boost, Winter Festival (sirf coin bonus / sale) |
| Missing | Region registry, doosri qatar / naya tier, area-name banner, NPC services, zone-specific economy, world events, hidden area |

## 2. Module 49 (change11): kya aaya
- `Regions.luau` (shared): Region -> Zones, har zone ka Kind, rang, Highlights. Map isi se banta hai.
- `WorldExpansion.luau` (server): naye zone builders + roads + area tracking. Core `WorldService` ko sirf 6 chhote hook mile.
- 2 naye zones, dusri qatar (z = 330), "Southern Frontier" region:
  - **Pet Meadow** (Companions): Pet Shop -> Pets panel, Fusion Pen -> Fusion panel, Pip the Pet Trainer, 4 golden stars. Unlock: 34 min + Family House.
  - **Forge Hill** (Gear): Gear Store -> Gear panel, Skill Academy (terrace par) -> Skills panel, Great Anvil, Forge Master Brak, 4 golden stars. Unlock: 40 min + Big House.
- Fast travel: zone ko pehli baar chal ke dekhna padta hai, phir Map se teleport (`World.FastTravelNeedsVisit`; false karo to purana rule).
- Area banner: zone/Town me aate hi naam dikhta hai (rang region ka).
- Map UI: region sections, accent rang, Highlights, live requirement ("Locked: needs 12 more min of play + Big House"), found n/m.
- Layouts alag: Meadow = khula, gol fence, nikhra raasta; Forge = terrace + seedhiyan, lantern raasta, pathar.

## 3. Naya zone kaise jodein (scalable recipe)
1. `src/shared/World.luau`: zone entry (Id, Name, Unlock, X, Z, Row, Desc, Ground, Material), 4 stars, 1-2 NPC.
2. `src/shared/Unlocks.luau`: `Zone<Id>` unlock (Minutes + House).
3. `src/shared/Regions.luau`: region ke `Zones` me Id, aur `Info[Id]` (Kind, Accent, Highlights).
4. `src/server/Services/WorldExpansion.luau`: `Builders.<Id> = function(model, zone, kit) ... end`. Building se panel kholna ho to `kit.openPanelFor(feature, panel)` aur `WorldUI.PANELS` me panel ka naam.
Koi service / UI dobara nahi likhni padti.

## 4. Aage ke modules (proposal, har ek alag script)
| Module | Script | Content |
| --- | --- | --- |
| 50 | change12.ps1 | NPC services: har NPC ka kaam (Pip = pet tip + free hatch hint, Brak = gear discount hour), daily NPC errand (QuestService me) |
| 51 | change13.ps1 | Zone economy: Market stalls ka rotating stock, Workshop contracts (coins + stones), Forge enhancement-stone shop |
| 52 | change14.ps1 | World events: Market Day (stalls sale), Meteor Night (extra golden stars), Visiting Merchant NPC |
| 53 | change15.ps1 | Hidden area + secret star trail, region completion rewards, transport (bike / bus stop fast travel) |
| 54 | change16.ps1 | Third region (sirf agar nayi mechanic ho: resources / crafting) |

Rule: koi map sirf count badhane ke liye nahi. Har zone ka kaam, shakal aur reward alag hona chahiye.
