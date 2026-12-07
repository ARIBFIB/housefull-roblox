# Housefull - Progression Plan (change37 se aage)

Ye plan "Complete Gameplay Progression, Rewards, Equipment, Upgrades" wali design brief ko Housefull ke maujooda code (v0.36.0) par laga kar banaya gaya hai.
Har module ek `changeN.ps1` hai: do baar chalane par kuch nahi badalta, aur server har inaam / kharch check karta hai.

## Pehle ek sachchai
Housefull "level-based" game nahi hai (koi stage nahi jise complete karte hain). Brief ka "level completion" yahan teen cheezon se banta hai:
1. **Player Level** (XP se) - har level-up par inaam + permanent coin bonus. (change37)
2. **Milestones** - job levels, house levels, rebirth, achievements. (change41 me inhe "Milestone Reveal" screen milegi)
3. **Area progression** - naye zones level se khulte hain. (change43)

## Connected loop (isi par sab bana hai)
Kaam karo (job / coin / kharid / place) -> XP -> Player Level -> inaam (coins, gems, materials) -> Equipment -> Enhancement / Evolution
-> zyada kamai + naye skills -> naye areas -> mushkil quests -> Prestige -> dobara naya goal.

## Roadmap

| Module | Script | Kya aata hai | Brief ka hissa |
| --- | --- | --- | --- |
| 37 | change37.ps1 | **Player Level + XP**, level inaam (coins, gems), har level par +0.5% coin bonus, Lv chip + panel + level-up banner | 1, 2, 6 (Player Level), 14 |
| 38 | change38.ps1 | **Inventory + Equipment**: slots (Tool, Accessory, Charm), rarity, equip/unequip, lock, compare. Equipment asli kamai par asar daalta hai (collect, jar, coins). Materials (Enhancement Stone) shuru | 3, 6 (Equipment) |
| 39 | change39.ps1 | **Enhancement + Rarity + Evolution**: item level upgrade (coins + stones), 7 rarity tiers, evolve (level + material + challenge) | 4 |
| 40 | change40.ps1 | **Skill tree**: har level par skill point, 3 branches (Collector, Builder, Trader), passive bonuses, ek respec | 5 |
| 41 | change41.ps1 | **Quests v2**: weekly, story missions, exploration, equipment missions; milestone reveal screen | 8, 2, 14 |
| 42 | change42.ps1 | **Collection Book** + Pet leveling / evolution, set bonuses | 9, 6 (Collection) |
| 43 | change43.ps1 | **Naye areas** (level se khulte hain, naye resources / NPC / quests), building level, production stages | 7, 10, 12 |
| 44 | change44.ps1 | **Prestige / endgame**, co-op events, secure trading review, sounds aur polish | 13, 16, 14 |

Bank, Facilities, Upgrades, Pets, Social, Leaderboards pehle se maujood hain; naye modules unhe jorte hain (naya system alag nahi banate).

## Rules jo har module follow karta hai
- Server hi XP, inaam, upgrade aur equip decide karta hai; client sirf dikhata hai.
- Purane saves chalte rahein (har naya data field default ke saath reconcile hota hai).
- Koi dummy button nahi: jo UI aaye wo kaam kare.
- Maali jhatka narm: coins khatam hon to equipment, level, buildings, trophies kabhi nahi jate.
- Grinding kam: har upgrade ka cost aur level ka XP `shared/*.luau` me tune hota hai.

## change37 ke numbers (tune karne ke liye `src/shared/Levels.luau`)
- Max level 50. Level 1 se 2 ke liye 50 XP, level 10 par 120, level 25 par 490, level 49 par 4850. Kul ~52,800 XP.
- XP: Job 20, Buy 6, Place 4, Coin 1.
- Inaam: level L par `100 x L` coins (raw, multiplier nahi). Har 5wen level par gems (5 se 30). Kul 127,400 coins aur 175 gems.
- Level ka faida: har level par +0.5% coin multiplier (level 50 par +24.5%), baqi multipliers me ADD hota hai.
- Level rebirth par reset nahi hota. Purane players ko shuruati level (house level + rebirth se) milta hai, backpay nahi.
