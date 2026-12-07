# Housefull - Game Design and Monetization Plan

## 1. Vision
Housefull is a cozy home-empire game. It plays like a tycoon (everything you own earns, everything can be
upgraded, you always have something to buy next) but the game never uses the word "tycoon". Players think
they are decorating and growing a home; underneath, a tight earn - buy - upgrade - prestige loop keeps them playing.

Target: 9-16 year olds on mobile and PC. Sessions of 10-25 minutes, many return visits per week.

## 2. Core loops
- **Minute loop (active)**: collect coins in the city, run jobs (Courier, Cleanup), keep the streak bonus.
- **Session loop (build)**: spend coins on furniture, place it, watch the house fill up and look better.
- **Meta loop (growth)**: furniture earns passive income, plots upgrade into bigger houses, rebirth into a new
  neighborhood for a permanent multiplier.
- **Return loop (retention)**: daily reward streak, daily quests, timed events, leaderboards.

## 3. Currencies
| Currency | How you get it | What it is for |
| --- | --- | --- |
| Coins (soft) | collecting, jobs, passive income, daily rewards | furniture, plot upgrades, helpers |
| Gems (premium) | Robux packs, rare rewards (daily streak day 7, quests) | boosts, premium furniture, cosmetics |
| Robux (real money) | bought by players | passes, coin packs, gem packs, boosts |

Coin multiplier = x1 + passes + boost + Premium bonus (all added, never multiplied together, so it cannot explode).
Bought coin packs are NOT multiplied.

## 4. How the developer earns (real money)
1. **Game passes** (one-time): 2x Coins (R$ 399), VIP (R$ 799). Later: Auto Collect, Extra Plot Space, Helper Slots.
2. **Developer products** (repeatable): coin packs, gem packs, 30 min boost. Always keep a cheap R$ 49 / 99 option.
3. **Premium Payouts**: Roblox pays you for time that Premium members spend in your game. Keep them engaged
   (daily rewards, long goals) and give them the small coin bonus so they feel valued.
4. **Engagement**: more sessions and longer sessions raise discovery. Retention features are also a revenue feature.
5. **Limited-time offers** (later modules): weekend boost bundles, seasonal furniture sets for gems.

Rules we follow so the game stays safe on Roblox: no paid random items without published odds, no pressure
text on young players, purchases only through MarketplaceService, receipts handled idempotently.

## 5. Economy design (starting numbers, tune with real data)
- First furniture (Chair 25, Plant 30) affordable in the first 2-3 minutes.
- Mid items (Sofa 150, TV 200) in about 10 minutes of normal play.
- Passive income furniture (Module 2): each item adds coins per second, bigger items earn more; payback 4-8 minutes.
- Plot upgrade tiers (Module 3): cost grows about x2.5 each tier, income grows about x2.
- Rebirth (Module 3): needs a big coin goal, resets coins and furniture, keeps gems and passes,
  gives +25% permanent multiplier per rebirth.
- Rule of thumb: a free player reaches every goal; a paying player reaches it 2-4x faster.

## 6. Module roadmap (each one is a single changeN.ps1)
| Module | Script | Content |
| --- | --- | --- |
| 1 | change9.ps1 | Economy v2: gems, multiplier, boosts, Robux store (passes + products), safe receipts, store UI, this plan |
| 2 | change10.ps1 | Income furniture, Income Jar to collect, offline earnings, Auto Collect pass |
| 3 | change11.ps1 | Plot upgrades (bigger house, new rooms), Rebirth (move to a new neighborhood) |
| 4 | change12.ps1 | Daily reward streak, daily quests, achievements, gem rewards |
| 5 | change13.ps1 | Premium furniture sets bought with gems, VIP area, limited-time offers |
| 6 | change14.ps1 | Helpers (auto-collect pets/workers), social: visit friends' houses, like and rate houses |
| 7 | change15.ps1 | Leaderboards (richest, best house), events, tutorial and onboarding |
| 8 | change16.ps1 | Polish: sounds, effects, mobile UI pass, analytics (economy events), anti-exploit pass |

## 7. Setup checklist after Module 1
1. Publish the place to Roblox (File > Publish to Roblox) so it has an experience.
2. Creator Hub > Monetization > Passes: create "2x Coins" and "VIP". Copy each ID.
3. Creator Hub > Monetization > Developer Products: create the 6 products. Copy each ID.
4. Paste the IDs into src/shared/Monetization.luau (replace the 0 values) and set the same Robux prices.
5. Studio: Game Settings > Security > turn on "Enable Studio Access to API Services" so saving works while testing.
6. Test purchases in Studio (Roblox shows a test purchase window, no real Robux are spent in Studio).

## 8. Quality bar
- Server validates every purchase, placement and reward. The client never decides amounts.
- Every new data field has a default and is reconciled, so old saves keep working.
- Every module is idempotent: running its script twice changes nothing the second time.

## 9. Roadmap v2 (change29 onwards)
| Module | Script | Content |
| --- | --- | --- |
| 21 | change29.ps1 | 7 new furniture items, premium Gem furniture (Crystal Lamp, Royal Armchair, Golden Piano), Sell button, README fix |
| 22 | change30.ps1 | Plot capacity 12, server-full handling |
| 23 | change31.ps1 | Daily Spin wheel (1 free/day + gem spins, odds shown) |
| 23b | - | Real sounds/music: needs your own asset IDs (Sfx.luau, SettingsUI MUSIC_ID) |
| 24-26 | change32.ps1 | Limited events (Weekend Boost, Winter Festival), House Decor, Gardening + Bike jobs with job levels (one combined script) |
| 27 | change33.ps1 | Rebirth preview screen, Titles (8 badges over the head), daily gems for top-3 Most Rebirths |
| 28 | change34.ps1 | Analytics (economy, onboarding funnel, activity events), Workshop + Park jobs |
| 29 | change35.ps1 | Pet Fusion (3 Common / 4 Uncommon / 6 Rare -> next rarity, coin fee) |
| 30 | change36.ps1 | Menu declutter: Spin, Decor, Titles, Fusion join the progressive Unlock list |
| 31 | change37.ps1 | Player Level + XP, level rewards, +0.5% coin bonus per level (see docs/PROGRESSION_PLAN.md for change38-44) |
| 32 | change2.ps1 | Inventory + Equipment (Module 38): Gear button, 3 slots, rarity, equip / lock / sell, coin Gear shop, level-reward gear. Tool = coins, Accessory = house income, Charm = Jar size |
| 33 | change3.ps1 | Enhancement + Evolution (Module 39): item levels 1-10 with coins + Enhancement Stones, evolve into the next rarity (Common -> Rare, Rare -> Legendary, Epic -> Mythic), stone shop, upgrade / evolve effects |
| 34 | change4.ps1 | Skill Tree (Module 40): 1 skill point per level from level 2, 3 branches (Collector, Builder, Trader), 6 skills x 5 ranks, one free respec then 20 gems |
| 35 | change5.ps1 | Quests v2 (Module 41): weekly quests (3, UTC week, +10 gems bonus), 11 story missions, gear Upgrade / Evolve missions, Milestone Reveal banner, Missions button |
| 36 | change6.ps1 | More menu (change6): 8 main buttons stay in the bar, the rest move into a "More" popup grid (phone friendly) |
| 37 | change7.ps1 | UI Design System (Module 45): Theme tokens, UIKit components (buttons with 8 variants, disabled / loading / flash, cards, panels, progress bars, toggles, tooltips, confirm modal), global button polish (border, hover, press, sounds, disabled reasons), docs/UI_DESIGN_SYSTEM.md |
| 38 | change8.ps1 | UI Design System v2 (Module 46): Input, Slider, Dropdown, Tabs, ItemCard, Locked states, CostButton, Alert, Toast styles (success / warning / error / info), touch + responsive fixes, Upgrades and Settings screens on UIKit |
| 39 | change9.ps1 | Shop + Skills on UIKit (Module 47): Shop tabs (All / Coins / Gems / Event), affordability + event lock on Buy, Skills rank bars, Confirm popup for reset |
| 40 | change10.ps1 | Missions + Facilities on UIKit (Module 48): Story / Weekly tabs with claim badge, Facilities stored bars, Build / Upgrade / Locked / Need states with reasons |
| 41 | change11.ps1 | Content Pack 1 (Module 49): +39 furniture (31 coins, 8 gems), +12 pets, +3 eggs (Meadow, Mystic, Cosmic), +17 trophies, pet limit 60 |
| 42 | change12.ps1 | Jobs Pack (Module 50): 8 new jobs (Fishing, Cooking, Window Washing, Postal, Pet Walking, Taxi, Photo, Treasure), 20 job levels |
| 43 | change13.ps1 | World Region 2 (Module 51): Beach Cove, Snow Peak, Neon District (second zone row, Z = 330), 7 working buildings, 3 NPCs, 12 stars, data-driven World.Props, new roads |
| 44 | change14.ps1 | World fix (Module 52): Meadow/Forge hataye (change13 ke Beach/Snow/Neon se takra rahe the), Regions v2 (Southern Frontier = Beach/Snow/Neon, "More Areas" fallback), area banner, fast travel after first visit, region Map, building panels restored |
| 45 | change1.ps1 | World Module R3: Far Lands region (Dune Bazaar + Crystal Cavern), resource nodes, daily errands, 8 secret spots, region completion rewards |
| 46 | change2.ps1 | World Module R4: Market Day + Meteor Night events (node bonuses, banner) |
| 47 | change3.ps1 | World Module R5: 4 bus stops that open the World Map |
| 48 | change4.ps1 | World Module R6: NPC daily gift (Tier x 25 coins) |
| 49 | change5.ps1 | Animation system: character poses, camera FX, panel pop-in, reward FX, world life, furniture pop, pets, day/night, rain |
| 50 | change2.ps1 | Animation pass 2: Work pose, dust / landing puffs, resource node + job feedback, region world life, zone weather (snow / sand / motes / sparks), area whoosh, equipped gear visuals |
| 51 | change3.ps1 | Animation pass 3: buildings (door opens, roof bounce, night door glow), Claim buttons pulse when ready |
| 52 | change4.ps1 | Real sounds: downloads Kenney CC0 interface sounds, uploads to Roblox (Open Cloud), Sfx uses shared/SoundIds.luau |
| 53 | - | Ideas: NPC services, zone economy, world events (see WORLD_DESIGN.md), seasonal pass (needs your Robux product IDs), gifting (safety review first) |
