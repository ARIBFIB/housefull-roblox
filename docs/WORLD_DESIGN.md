# Housefull - World Design

Prompt 19 (Complete Game World Architecture) ka audit + plan. Har module ek changeN.ps1 hai.

## 1. World ab (change14 ke baad)
| Cheez | Halat |
| --- | --- |
| Hub | Town + plots, jobs, coin pad |
| Region 1: Town Outskirts | Sunny Market (trade, Bank, Upgrades), Lakeside Park (relax, stars), Workshop Row (Facility Hall) |
| Region 2: Southern Frontier | Beach Cove (Pet Fusion Hut, Lucky Wheel), Snow Peak (Gear Lodge, Skill Cabin), Neon District (Mission Center, Decor Studio, Titles Hall) |
| Unlocks | Playtime + house level, server decide karta hai (Unlocks.luau) |
| Travel | Roads + Map Go. Zone pehli baar chal ke dekhna zaroori, phir fast travel (`World.FastTravelNeedsVisit`) |
| Map | Region sections, rang, Highlights, live requirement ("Locked: needs 12 more min of play + Big House") |
| Area banner | Zone / Town me aate hi naam dikhta hai |
| NPC | 6 (har zone me 1): dialogue + 1 baar coin reward |
| Hidden collectibles | 24 golden stars |
| Events | Weekend Boost, Winter Festival |

## 2. Registry (scalable recipe)
Naya zone jodna:
1. `src/shared/World.luau`: `addZone`, 4 stars, NPC, `World.Props[zoneId]` (data se bante props).
2. `src/shared/Unlocks.luau`: `Zone<Id>` unlock (Minutes + House).
3. `src/shared/Regions.luau`: region ke `Zones` me Id + `Info[Id]` (Kind, Accent, Highlights). Na likho to zone Map me "More Areas" me aata hai.
4. Khaas building chahiye to `WorldExpansion.Builders[zoneId]`; panel kholne wali building ke liye Props me `Feature` + `Panel`, aur `WorldUI.PANELS` me panel ka naam.

## 2b. Module R3 (change1): Far Lands + world activities
| Cheez | Detail |
| --- | --- |
| Region 3: Far Lands (Tier 3) | Dune Bazaar (desert, Pet Market, Spice crates, Sun Pyramid) + Crystal Cavern (underground, Crystal Forge, crystal veins, rare gem vein). Row 3, Z = 470. Unlock: 80 / 100 min + Mansion |
| Resource nodes | Spice Crate 60 coins / 90s, Crystal Vein 120 coins / 120s, Rare Gem Vein 1 gem / 15 min. Server cooldown per player (`World.NodeKinds`) |
| Daily errand | Ek NPC se saaman lo, doosre NPC ko do. 10 errands, UTC din se badalte hain, dono zones khule hon to hi. 150-500 coins (+1 gem cross-region). Map me "Daily Errand" row |
| Secret spots | 8 chhupi jagah (har zone me 1), paas jao to ek baar inaam. Halki sparkle ishara deti hai. Map me "Secrets n/8" |
| Region reward | Region ke sab zones dekho + uske sab golden stars: Tier x 1000 coins + Tier x 5 gems (ek baar) |
| Code | `WorldActivities.luau` (server) + data `World.luau`. Naya node / secret / errand = sirf data |

## 2c. Module R4 (change2): World events
| Event | Kab (UTC) | Asar |
| --- | --- | --- |
| Market Day | Har Wednesday | Spice crates + crystal veins coins x2 |
| Meteor Night | Har roz 17:00-18:00 | Rare Gem Vein cooldown 3x kam |
Banner khud dikhta hai (EventBanner Events.Order se chalta hai). Naya event = Events.luau me ek entry + IsActive / SecondsLeft.

## 2d. Module R5 (change3): Bus stops
4 bus stops (Town + har region row) sadak ke kinare. E dabao = World Map khulta hai (Sunny Market unlock ke baad). Naya stop = World.BusStops me ek entry.

## 2e. Module R6 (change4): NPC daily gift
Har NPC se roz (UTC) pehli baat par tohfa: region Tier x 25 coins. 8 NPC = roz ghoomne ki wajah.

## 3. Aage ke modules (proposal)
| Module | Content |
| --- | --- |
| Next | NPC services: dialogue ke saath button (Pets / Gear kholo, daily gift), daily NPC errand |
| After | Zone economy: Market stalls ka rotating stock, Workshop contracts, Snow Peak stone shop |
| After | World events: Market Day, Meteor Night (extra stars), Visiting Merchant |
| After | Hidden area + secret star trail, region completion rewards, transport (bike / bus stop) |

Rule: koi map sirf count badhane ke liye nahi. Har zone ka kaam, shakal aur reward alag hona chahiye.
