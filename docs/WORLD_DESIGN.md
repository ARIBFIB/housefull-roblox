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

## 3. Aage ke modules (proposal)
| Module | Content |
| --- | --- |
| Next | NPC services: dialogue ke saath button (Pets / Gear kholo, daily gift), daily NPC errand |
| After | Zone economy: Market stalls ka rotating stock, Workshop contracts, Snow Peak stone shop |
| After | World events: Market Day, Meteor Night (extra stars), Visiting Merchant |
| After | Hidden area + secret star trail, region completion rewards, transport (bike / bus stop) |

Rule: koi map sirf count badhane ke liye nahi. Har zone ka kaam, shakal aur reward alag hona chahiye.
