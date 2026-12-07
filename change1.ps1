<#
 change3.ps1 - Housefull : Enhancement + Rarity + Evolution (Progression Module 39)
 Project folder se run karo (change2.ps1 = Inventory + Equipment ke baad):
   .\change3.ps1            (dobara chalane par kuch nahi badalta)

 Kya aata hai:
   1. Item level upgrade   Har item Lv 1 se 10 tak: coins + Enhancement Stones lagte hain. Har level par +10% stats. Upgrade se pehle agle level ke stats dikhte hain
   2. Evolution            Item Lv 10 + player level + coins + stones -> agli rarity (Common -> Rare, Rare -> Legendary, Epic -> Mythic). 9 naye evolved items.
                           Naya item level 5 se shuru hota hai (hamesha purane se behtar), slot / pehna hua / lock wahi rehta hai
   3. Enhancement Stones   Har claim kiye hue player level par 2 stones (+1 har 10 level par), ya Gear shop me 300 coins ka ek (1 ya 5)
   4. Rarity tiers         7 tiers (Common ... Unique) pehle se hain; ab Rare / Legendary / Mythic gear evolution se milta hai
   5. Effects              Upgrade par chhota "UPGRADED!" pop, evolution par bada gold "EVOLVED!" banner; har 3 item level par ek star
   6. Server-side          Upgrade / Evolve / BuyStone ko server check karta hai (coins, stones, levels). Stones data.Materials.Stone me save hote hain
   7. Config version 0.39.0, docs/GAME_DESIGN.md roadmap

 Ye script 3 files dobara likhta hai (Equipment.luau, EquipmentService.luau, EquipmentUI.luau). Purani files ka backup
 _backup\change3\... me rakha jata hai (agar aap ne unme apni tuning ki ho to wahan se wapas le lo).
 Purane players: unke saare claim kiye hue levels ke stones pehli baar load par mil jate hain (ek baar).
 Tuning: sab numbers src/shared/Equipment.luau me (UpgradeCost, Evolutions, StonePrice, StonesForLevel).
 Testing: level claim karo -> "+N Enhancement Stones" toast. Gear kholo, item chuno, Upgrade dabao. Shop tab me stones kharido.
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

# Ek file me kai (old -> new) badlaav. Har badlaav ke liye:
#   - agar $Done (nishani) pehle se file me hai -> skip (idempotent)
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


# Pehle se maujood file ko naye content se badalta hai. Purani file _backup\change3\ me copy hoti hai (agar alag ho). Same ho to kuch nahi.
function Overwrite-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $new = (Normalize $Content).TrimStart("`r","`n")
    if (-not $new.EndsWith("`n")) { $new += "`n" }
    if (Test-Path $full) {
        $old = Normalize ([System.IO.File]::ReadAllText($full))
        if ($old -ceq $new) { Info "Already up to date: $RelPath"; return }
        $bak = Join-Path $Root (Join-Path '_backup/change3' $RelPath)
        $bakDir = Split-Path $bak -Parent
        if (-not (Test-Path $bakDir)) { New-Item -ItemType Directory -Path $bakDir -Force | Out-Null }
        Copy-Item $full $bak -Force
        Info "Backup: _backup/change3/$RelPath"
    }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

foreach ($need in 'src/shared/Config.luau','src/shared/Equipment.luau','src/server/Services/EquipmentService.luau','src/client/EquipmentUI.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Pehle change2.ps1 chalao (Inventory + Equipment), phir ye script."
        return
    }
}
$eqCheck = [System.IO.File]::ReadAllText((Join-Path $Root 'src/shared/Equipment.luau'))
if (-not $eqCheck.Contains('Equipment.Bonus')) {
    Warn "Equipment.luau change2 wali nahi lagti. Pehle change2.ps1 chalao. Ab ruk raha hoon."
    return
}

Info "Step 1/3: shared + server files (Equipment.luau, EquipmentService.luau)"
$f_equipment = @'
--!nonstrict
-- Equipment (change2 / Module 38): gear catalog, rarity, stats. Shared; SERVER decides who owns / equips what.
-- 3 slots: Tool (coin earnings), Accessory (house income), Charm (Income Jar size). Stats are ADDED, never multiplied together.
-- change3: item levels (upgrade with coins + Enhancement Stones), evolution into the next rarity, stones from level rewards / shop.
-- Tune numbers here: stats, prices, level drops, sell values.

local Equipment = {}

Equipment.Slots = { "Tool", "Accessory", "Charm" }
Equipment.SlotNote = { Tool = "Boosts coins you earn", Accessory = "Boosts house income", Charm = "Makes the Income Jar bigger" }
Equipment.MaxLevel = 10
Equipment.StatOrder = { "CoinMult", "IncomeMult", "JarSize" }
Equipment.StatNames = { CoinMult = "Coin earnings", IncomeMult = "House income", JarSize = "Income Jar size" }

-- Rarity order = weak to strong. Sell = coins when sold (shop items sell for 40% of the price instead).
Equipment.Rarities = {
	{ Id = "Common", Color = Color3.fromRGB(190, 195, 205), Sell = 40 },
	{ Id = "Uncommon", Color = Color3.fromRGB(110, 210, 120), Sell = 150 },
	{ Id = "Rare", Color = Color3.fromRGB(90, 160, 255), Sell = 600 },
	{ Id = "Epic", Color = Color3.fromRGB(190, 110, 255), Sell = 2000 },
	{ Id = "Legendary", Color = Color3.fromRGB(255, 170, 40), Sell = 8000 },
	{ Id = "Mythic", Color = Color3.fromRGB(255, 90, 120), Sell = 30000 },
	{ Id = "Unique", Color = Color3.fromRGB(80, 235, 235), Sell = 100000 },
}
Equipment.RarityById = {}
Equipment.RarityIndex = {}
for i, r in Equipment.Rarities do
	Equipment.RarityById[r.Id] = r
	Equipment.RarityIndex[r.Id] = i
end

-- Drop = the player level whose reward gives this item. Price + ReqLevel = can be bought with coins in the Gear shop.
Equipment.Items = {
	{ Id = "RustyBasket", Name = "Rusty Basket", Slot = "Tool", Rarity = "Common", Drop = 2, Desc = "An old basket. Better than bare hands.", Stats = { CoinMult = 0.05 } },
	{ Id = "CollectorNet", Name = "Collector Net", Slot = "Tool", Rarity = "Uncommon", Price = 1500, ReqLevel = 5, Desc = "A wide net that catches more coins.", Stats = { CoinMult = 0.10 } },
	{ Id = "GoldenScoop", Name = "Golden Scoop", Slot = "Tool", Rarity = "Rare", Drop = 15, Desc = "Scoops coins by the handful.", Stats = { CoinMult = 0.20 } },
	{ Id = "StarHarvester", Name = "Star Harvester", Slot = "Tool", Rarity = "Epic", Drop = 30, Desc = "Pulls coins out of thin air.", Stats = { CoinMult = 0.35 } },

	{ Id = "LuckyScarf", Name = "Lucky Scarf", Slot = "Accessory", Rarity = "Common", Drop = 3, Desc = "Warm and a little bit lucky.", Stats = { IncomeMult = 0.05 } },
	{ Id = "BuilderBelt", Name = "Builder Belt", Slot = "Accessory", Rarity = "Uncommon", Price = 2500, ReqLevel = 8, Desc = "Your furniture works a bit harder.", Stats = { IncomeMult = 0.10 } },
	{ Id = "ArchitectGlasses", Name = "Architect Glasses", Slot = "Accessory", Rarity = "Rare", Drop = 20, Desc = "See where every coin can come from.", Stats = { IncomeMult = 0.20 } },
	{ Id = "ComfortCrown", Name = "Comfort Crown", Slot = "Accessory", Rarity = "Epic", Drop = 40, Desc = "A cozy house earns like a palace.", Stats = { IncomeMult = 0.35 } },

	{ Id = "CopperCoin", Name = "Copper Coin Charm", Slot = "Charm", Rarity = "Common", Drop = 4, Desc = "Gives your jar a little more room.", Stats = { JarSize = 0.10 } },
	{ Id = "PiggyCharm", Name = "Piggy Charm", Slot = "Charm", Rarity = "Uncommon", Price = 2000, ReqLevel = 6, Desc = "A tiny piggy bank for your jar.", Stats = { JarSize = 0.20 } },
	{ Id = "VaultKey", Name = "Vault Key", Slot = "Charm", Rarity = "Rare", Drop = 25, Desc = "Opens a much bigger jar.", Stats = { JarSize = 0.40 } },
	{ Id = "HeartOfHome", Name = "Heart of Home", Slot = "Charm", Rarity = "Epic", Drop = 45, Desc = "The warmest charm in the house.", Stats = { JarSize = 0.60, CoinMult = 0.05 } },

	-- Evolved gear (only by evolving; see Equipment.Evolutions)
	{ Id = "SilverBasket", Name = "Silver Basket", Slot = "Tool", Rarity = "Rare", Desc = "The old basket, polished and reinforced.", Stats = { CoinMult = 0.14 } },
	{ Id = "SilkScarf", Name = "Silk Scarf", Slot = "Accessory", Rarity = "Rare", Desc = "Lucky and now beautifully soft.", Stats = { IncomeMult = 0.14 } },
	{ Id = "SilverCoinCharm", Name = "Silver Coin Charm", Slot = "Charm", Rarity = "Rare", Desc = "A shiny charm with real room inside.", Stats = { JarSize = 0.28 } },
	{ Id = "RoyalScoop", Name = "Royal Scoop", Slot = "Tool", Rarity = "Legendary", Desc = "A scoop fit for a coin king.", Stats = { CoinMult = 0.30 } },
	{ Id = "MasterGlasses", Name = "Master Glasses", Slot = "Accessory", Rarity = "Legendary", Desc = "Every room becomes a money maker.", Stats = { IncomeMult = 0.30 } },
	{ Id = "GrandVaultKey", Name = "Grand Vault Key", Slot = "Charm", Rarity = "Legendary", Desc = "Opens the biggest jar in town.", Stats = { JarSize = 0.60 } },
	{ Id = "CosmicHarvester", Name = "Cosmic Harvester", Slot = "Tool", Rarity = "Mythic", Desc = "Harvests coins from the stars.", Stats = { CoinMult = 0.50 } },
	{ Id = "ImperialCrown", Name = "Imperial Crown", Slot = "Accessory", Rarity = "Mythic", Desc = "The house earns like an empire.", Stats = { IncomeMult = 0.50 } },
	{ Id = "HeartOfEverything", Name = "Heart of Everything", Slot = "Charm", Rarity = "Mythic", Desc = "Every home starts with this heart.", Stats = { JarSize = 0.90, CoinMult = 0.08 } },
}

-- Evolution: item must be at ItemLevel, player at PlayerLevel, and you pay Coins + Stones. The new item
-- (keeps its slot, worn state and lock) at item level EvolveStartLevel, so it is always better than the old item. Rarity jumps: Common -> Rare, Rare -> Legendary, Epic -> Mythic.
Equipment.Evolutions = {
	RustyBasket = { To = "SilverBasket", ItemLevel = 10, PlayerLevel = 12, Coins = 2000, Stones = 20 },
	LuckyScarf = { To = "SilkScarf", ItemLevel = 10, PlayerLevel = 12, Coins = 2000, Stones = 20 },
	CopperCoin = { To = "SilverCoinCharm", ItemLevel = 10, PlayerLevel = 12, Coins = 2000, Stones = 20 },
	GoldenScoop = { To = "RoyalScoop", ItemLevel = 10, PlayerLevel = 30, Coins = 8000, Stones = 40 },
	ArchitectGlasses = { To = "MasterGlasses", ItemLevel = 10, PlayerLevel = 30, Coins = 8000, Stones = 40 },
	VaultKey = { To = "GrandVaultKey", ItemLevel = 10, PlayerLevel = 30, Coins = 8000, Stones = 40 },
	StarHarvester = { To = "CosmicHarvester", ItemLevel = 10, PlayerLevel = 50, Coins = 25000, Stones = 80 },
	ComfortCrown = { To = "ImperialCrown", ItemLevel = 10, PlayerLevel = 50, Coins = 25000, Stones = 80 },
	HeartOfHome = { To = "HeartOfEverything", ItemLevel = 10, PlayerLevel = 50, Coins = 25000, Stones = 80 },
}

-- Enhancement Stones: 2 per player level reward (+1 per 10 levels) and a coin shop
Equipment.StonePrice = 300
Equipment.MaxStones = 999
function Equipment.StonesForLevel(level: number): number
	if level < 2 then
		return 0
	end
	return 2 + level // 10
end

Equipment.ById = {}
Equipment.DropList = {} -- sorted: { Level, Id }
for _, def in Equipment.Items do
	Equipment.ById[def.Id] = def
	if def.Drop then
		table.insert(Equipment.DropList, { Level = def.Drop, Id = def.Id })
	end
end
table.sort(Equipment.DropList, function(a, b)
	return a.Level < b.Level
end)
for fromId, evo in Equipment.Evolutions do
	local target = Equipment.ById[evo.To]
	if target then
		target.EvolvedFrom = fromId
	end
end

Equipment.EvolveStartLevel = 5

-- Cost to raise an item from level `level` to level + 1: coins + stones (nil at max level)
function Equipment.UpgradeCost(def, level: any)
	local lv = Equipment.ClampLevel(level)
	if lv >= Equipment.MaxLevel then
		return nil
	end
	local rar = Equipment.RarityIndex[def.Rarity]
	return {
		Coins = math.floor(80 * lv ^ 1.5 * (0.6 + 0.4 * rar)),
		Stones = 1 + lv // 3,
	}
end

-- One star per 3 item levels (visual milestone marker)
function Equipment.Stars(level: any): string
	return string.rep("*", Equipment.ClampLevel(level) // 3)
end

function Equipment.ClampLevel(level: any): number
	return math.clamp(math.floor(tonumber(level) or 1), 1, Equipment.MaxLevel)
end

-- Each item level adds +10% to the item's base stats (Lv 10 = x1.9)
function Equipment.LevelScale(level: any): number
	return 1 + 0.10 * (Equipment.ClampLevel(level) - 1)
end

-- Stats of one item at an item level: { CoinMult = 0.05, ... }
function Equipment.StatsOf(def, level: any)
	local out = {}
	local scale = Equipment.LevelScale(level)
	for stat, value in def.Stats do
		out[stat] = value * scale
	end
	return out
end

-- Total bonus of one stat from everything the player has equipped. data = the saved player data table.
function Equipment.Bonus(data, stat: string): number
	if type(data) ~= "table" or type(data.Equipment) ~= "table" then
		return 0
	end
	local r = data.Equipment
	if type(r.Items) ~= "table" or type(r.Equipped) ~= "table" then
		return 0
	end
	local total = 0
	for _, slot in Equipment.Slots do
		local uid = r.Equipped[slot]
		local item = uid ~= nil and r.Items[uid] or nil
		local def = type(item) == "table" and Equipment.ById[item.Id] or nil
		if def and def.Slot == slot then
			local value = def.Stats[stat]
			if value then
				total += value * Equipment.LevelScale(item.Lv)
			end
		end
	end
	return total
end

function Equipment.SellValue(def): number
	if def.Price then
		return math.floor(def.Price * 0.4)
	end
	return Equipment.RarityById[def.Rarity].Sell
end

-- The next item the player will get from a level reward (nil if none left)
function Equipment.NextDrop(claimedLevel: any)
	local lv = tonumber(claimedLevel) or 1
	for _, drop in Equipment.DropList do
		if drop.Level > lv then
			return drop.Level, Equipment.ById[drop.Id]
		end
	end
	return nil, nil
end

function Equipment.SourceText(def): string
	if def.EvolvedFrom then
		return `Evolved from {Equipment.ById[def.EvolvedFrom].Name}`
	end
	if def.Drop then
		return `Reward for reaching player level {def.Drop}`
	end
	if def.Price then
		return `Gear shop: {def.Price} coins (player level {def.ReqLevel})`
	end
	return "Special reward"
end

-- "+5% Coin earnings"
function Equipment.StatLine(stat: string, value: number): string
	local pct = math.floor(value * 1000 + 0.5) / 10
	return `{pct >= 0 and "+" or ""}{pct}% {Equipment.StatNames[stat]}`
end

return Equipment
'@
Overwrite-ProjectFile 'src/shared/Equipment.luau' $f_equipment

$f_equipservice = @'
--!nonstrict
-- EquipmentService (change2 / Module 38): inventory + equipment. SERVER decides everything; client only shows.
-- Data: data.Equipment = { Items = { ["i1"] = { Id, Lv, Locked } }, Equipped = { Tool = uid, ... }, Granted = { [itemId] = true }, NextUid }.
-- Sources: player level rewards (Equipment.Items[].Drop, given when the level reward is claimed), Gear shop (coins), nothing random.
-- Effects: coin earnings (DataService.GetMultiplier, added), house income + Income Jar size (IncomeService uses Equipment.Bonus).
-- change3: item level Upgrade (coins + stones), Evolve (next rarity), BuyStone. Stones: data.Materials.Stone, 2 per claimed player level.
-- Replicate: remotes EquipData (state), EquipAction (Equip / Unequip / Lock / Sell / Buy / Upgrade / Evolve / BuyStone), EquipRequest, EquipFX (effects).
-- Forgiving: gear is never lost when coins run out. Selling asks for a confirm on the client; Locked items cannot be sold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Equipment)

local EquipmentService = {}

local DataService
local remotes
local lastAction = {} -- [Player] = os.clock() (spam guard)
local ACTIONS = { Equip = true, Unequip = true, Lock = true, Sell = true, Buy = true, Upgrade = true, Evolve = true, BuyStone = true }

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

-- Keeps data.Equipment in a safe shape (old saves, bad values) and returns it
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Equipment) ~= "table" then
		data.Equipment = {}
	end
	local r = data.Equipment
	if type(r.Items) ~= "table" then
		r.Items = {}
	end
	if type(r.Equipped) ~= "table" then
		r.Equipped = {}
	end
	if type(r.Granted) ~= "table" then
		r.Granted = {}
	end
	r.NextUid = math.max(1, math.floor(tonumber(r.NextUid) or 1))
	r.StonesTo = math.max(0, math.floor(tonumber(r.StonesTo) or 0)) -- highest level whose stones were given
	if type(data.Materials) ~= "table" then
		data.Materials = {}
	end
	local stones = tonumber(data.Materials.Stone) or 0
	if stones ~= stones or stones < 0 then
		stones = 0
	end
	data.Materials.Stone = math.min(Equipment.MaxStones, math.floor(stones))

	for uid, item in r.Items do
		if type(uid) ~= "string" or type(item) ~= "table" or not Equipment.ById[item.Id] then
			r.Items[uid] = nil
		else
			item.Lv = Equipment.ClampLevel(item.Lv)
			item.Locked = item.Locked == true
		end
	end
	for _, slot in Equipment.Slots do
		local uid = r.Equipped[slot]
		if uid ~= nil then
			local item = r.Items[uid]
			if not item or Equipment.ById[item.Id].Slot ~= slot then
				r.Equipped[slot] = nil
			end
		end
	end
	return r, data
end

local function playerLevel(data): number
	local lv = type(data.Level) == "table" and tonumber(data.Level.Lv) or 1
	return math.max(1, math.floor(lv))
end

local function bonuses(data)
	local out = {}
	for _, stat in Equipment.StatOrder do
		out[stat] = Equipment.Bonus(data, stat)
	end
	return out
end

local function push(player: Player)
	local r, data = record(player)
	if not r or not player.Parent then
		return
	end
	local bonus = bonuses(data)
	player:SetAttribute("EqCoin", bonus.CoinMult)
	player:SetAttribute("EqIncome", bonus.IncomeMult)
	player:SetAttribute("EqJar", bonus.JarSize)

	local items, owned = {}, {}
	for uid, item in r.Items do
		table.insert(items, { Uid = uid, Id = item.Id, Lv = item.Lv, Locked = item.Locked })
		owned[item.Id] = true
	end
	table.sort(items, function(a, b)
		return (tonumber(string.sub(a.Uid, 2)) or 0) < (tonumber(string.sub(b.Uid, 2)) or 0)
	end)
	remotes.EquipData:FireClient(player, {
		Items = items,
		Equipped = table.clone(r.Equipped),
		Owned = owned,
		Bonus = bonus,
		Stones = data.Materials.Stone,
	})
end

local function addItem(r, id: string): string
	local uid = "i" .. r.NextUid
	r.NextUid += 1
	r.Items[uid] = { Id = id, Lv = 1, Locked = false }
	return uid
end

local function isEquipped(r, uid: string): boolean
	for _, slot in Equipment.Slots do
		if r.Equipped[slot] == uid then
			return true
		end
	end
	return false
end

-- Gives every level-reward item the player has already claimed (once each, tracked in Granted)
local function grantDue(player: Player)
	local r, data = record(player)
	if not r then
		return
	end
	local claimed = type(data.Level) == "table" and tonumber(data.Level.Claimed) or 0
	local names = {}
	for _, drop in Equipment.DropList do
		if claimed >= drop.Level and not r.Granted[drop.Id] then
			r.Granted[drop.Id] = true
			local def = Equipment.ById[drop.Id]
			local uid = addItem(r, drop.Id)
			if r.Equipped[def.Slot] == nil then
				r.Equipped[def.Slot] = uid -- empty slot: wear it right away
			end
			table.insert(names, def.Name)
		end
	end
	local stones = 0
	for level = r.StonesTo + 1, math.min(claimed, 50) do
		stones += Equipment.StonesForLevel(level)
	end
	if claimed > r.StonesTo then
		r.StonesTo = math.min(claimed, 50)
		data.Materials.Stone = math.min(Equipment.MaxStones, data.Materials.Stone + stones)
	end
	if #names > 0 or stones > 0 then
		local text = #names > 0 and `New gear: {table.concat(names, ", ")}. ` or ""
		if stones > 0 then
			text ..= `+{stones} Enhancement Stones. `
		end
		notify(player, text .. "Open Gear to use them.")
		task.spawn(DataService.Save, player)
	end
	push(player)
end

local function onAction(player: Player, action: any, arg: any)
	if type(action) ~= "string" or not ACTIONS[action] or type(arg) ~= "string" or #arg > 24 then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.15 then
		return
	end
	lastAction[player] = now

	local r, data = record(player)
	if not r then
		return
	end

	if action == "Buy" then
		local def = Equipment.ById[arg]
		if not def or not def.Price then
			return
		end
		for _, item in r.Items do
			if item.Id == arg then
				notify(player, "You already own that item.")
				return
			end
		end
		if playerLevel(data) < (def.ReqLevel or 1) then
			notify(player, `Reach player level {def.ReqLevel} to buy {def.Name}.`)
			return
		end
		if not DataService.TrySpend(player, def.Price) then
			notify(player, "Not enough coins.")
			return
		end
		local uid = addItem(r, arg)
		if r.Equipped[def.Slot] == nil then
			r.Equipped[def.Slot] = uid
		end
		notify(player, `Bought {def.Name}!`)
	elseif action == "BuyStone" then
		local n = tonumber(arg)
		if n ~= 1 and n ~= 5 then
			return
		end
		if data.Materials.Stone + n > Equipment.MaxStones then
			notify(player, "You cannot carry that many stones.")
			return
		end
		if not DataService.TrySpend(player, Equipment.StonePrice * n) then
			notify(player, "Not enough coins.")
			return
		end
		data.Materials.Stone += n
		notify(player, `Bought {n} Enhancement Stone{n > 1 and "s" or ""}.`)
	elseif action == "Unequip" then
		if not table.find(Equipment.Slots, arg) or r.Equipped[arg] == nil then
			return
		end
		r.Equipped[arg] = nil
	else
		local item = string.match(arg, "^i%d+$") and r.Items[arg] or nil
		if not item then
			return
		end
		local def = Equipment.ById[item.Id]
		if action == "Equip" then
			r.Equipped[def.Slot] = arg
			notify(player, `Equipped {def.Name}.`)
		elseif action == "Upgrade" then
			local cost = Equipment.UpgradeCost(def, item.Lv)
			if not cost then
				notify(player, `{def.Name} is already at max level.`)
				return
			end
			if DataService.GetCoins(player) < cost.Coins or data.Materials.Stone < cost.Stones then
				notify(player, `Upgrade needs {cost.Coins} coins and {cost.Stones} stones.`)
				return
			end
			if not DataService.TrySpend(player, cost.Coins) then
				return
			end
			data.Materials.Stone -= cost.Stones
			item.Lv += 1
			notify(player, `{def.Name} is now item level {item.Lv}!`)
			remotes.EquipFX:FireClient(player, "Upgrade", arg, item.Lv)
		elseif action == "Evolve" then
			local evo = Equipment.Evolutions[item.Id]
			if not evo then
				notify(player, "This item cannot evolve.")
				return
			end
			if item.Lv < evo.ItemLevel then
				notify(player, `Reach item level {evo.ItemLevel} first.`)
				return
			end
			if playerLevel(data) < evo.PlayerLevel then
				notify(player, `Reach player level {evo.PlayerLevel} to evolve this item.`)
				return
			end
			if DataService.GetCoins(player) < evo.Coins or data.Materials.Stone < evo.Stones then
				notify(player, `Evolution needs {evo.Coins} coins and {evo.Stones} stones.`)
				return
			end
			if not DataService.TrySpend(player, evo.Coins) then
				return
			end
			data.Materials.Stone -= evo.Stones
			item.Id = evo.To
			item.Lv = Equipment.EvolveStartLevel
			notify(player, `{def.Name} evolved into {Equipment.ById[evo.To].Name}!`)
			remotes.EquipFX:FireClient(player, "Evolve", arg, item.Lv)
		elseif action == "Lock" then
			item.Locked = not item.Locked
		elseif action == "Sell" then
			if isEquipped(r, arg) then
				notify(player, "Unequip it before selling.")
				return
			end
			if item.Locked then
				notify(player, "That item is locked. Unlock it first.")
				return
			end
			local value = Equipment.SellValue(def)
			r.Items[arg] = nil
			DataService.AddCoins(player, value, true)
			notify(player, `Sold {def.Name} for {value} coins.`)
		end
	end

	push(player)
	task.spawn(DataService.Save, player)
end

function EquipmentService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "EquipData", "EquipAction", "EquipRequest", "EquipFX" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.EquipAction.OnServerEvent:Connect(onAction)
	remotes.EquipRequest.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if lastAction[player] and now - lastAction[player] < 0.15 then
			return
		end
		lastAction[player] = now
		push(player)
	end)

	-- Equipped Tool adds to the coin multiplier (ADD, like pets and levels)
	local baseMultiplier = DataService.GetMultiplier
	DataService.GetMultiplier = function(player)
		local value = baseMultiplier(player)
		return value + Equipment.Bonus(DataService.GetData(player), "CoinMult")
	end

	DataService.OnLoaded(function(player)
		grantDue(player)
		player:GetAttributeChangedSignal("PlayerClaimed"):Connect(function()
			grantDue(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return EquipmentService
'@
Overwrite-ProjectFile 'src/server/Services/EquipmentService.luau' $f_equipservice

Info "Step 2/3: client file (EquipmentUI.luau)"
$f_equipui = @'
--!nonstrict
-- EquipmentUI (change2 / Module 38): "Gear" button + panel. 3 slot cards, inventory list (filter + sorted by rarity),
-- item details with compare against what you wear, Equip / Unequip / Lock / Sell, and a coin Gear shop tab.
-- change3: Upgrade (coins + Enhancement Stones, shows next-level stats), Evolve (next rarity), stone shop, upgrade / evolve effects.
-- Server decides everything (EquipAction remote). Data arrives from the server (EquipData remote).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Equipment)

local EquipmentUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(90, 90, 100)
local PANEL = Color3.fromRGB(24, 26, 34)
local ROW = Color3.fromRGB(42, 45, 56)
local ROW_ON = Color3.fromRGB(66, 70, 92)
local MUTED = Color3.fromRGB(170, 175, 190)
local WHITE = Color3.new(1, 1, 1)
local TweenService = game:GetService("TweenService")

local TABS = { "All", "Tool", "Accessory", "Charm", "Shop" }

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, color: Color3)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = WHITE
	b.Parent = parent
	corner(b, 8)
	return b
end

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function pct(v: number): number
	return math.floor(v * 1000 + 0.5) / 10
end

function EquipmentUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local dataRemote = remotes:WaitForChild("EquipData")
	local actionRemote = remotes:WaitForChild("EquipAction")
	local requestRemote = remotes:WaitForChild("EquipRequest")
	local fxRemote = remotes:WaitForChild("EquipFX")

	local state = { Items = {}, Equipped = {}, Owned = {}, Bonus = {}, Stones = 0 }
	local byUid = {}
	local filter = "All"
	local selected = nil -- inventory uid
	local selectedShop = nil -- shop item id
	local sellArmed = nil

	-- MenuBar finds the first TextButton of this gui as the toggle and the panel by name
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullEquipment"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = button(gui, "Gear", Color3.fromRGB(70, 100, 170))
	toggle.Name = "EquipToggle"
	toggle.Size = UDim2.fromOffset(100, 40)

	local panel = Instance.new("Frame")
	panel.Name = "EquipPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(580, 570)
	panel.BackgroundColor3 = PANEL
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 12)

	local title = label(panel, "Gear", 22, WHITE)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -80, 0, 28)

	local close = button(panel, "X", Color3.fromRGB(70, 72, 84))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(30, 30)

	local bonusText = label(panel, "", 14, GREEN)
	bonusText.Position = UDim2.fromOffset(16, 40)
	bonusText.Size = UDim2.new(1, -32, 0, 18)

	local nextText = label(panel, "", 13, MUTED, Enum.Font.Gotham)
	nextText.Position = UDim2.fromOffset(16, 58)
	nextText.Size = UDim2.fromOffset(360, 16)

	local stonesText = label(panel, "", 13, GOLD)
	stonesText.Position = UDim2.fromOffset(384, 58)
	stonesText.Size = UDim2.fromOffset(180, 16)
	stonesText.TextXAlignment = Enum.TextXAlignment.Right

	-- Slot cards ---------------------------------------------------------
	local slotCards = {}
	for i, slot in Equipment.Slots do
		local card = Instance.new("TextButton")
		card.AutoButtonColor = true
		card.Text = ""
		card.BackgroundColor3 = ROW
		card.Position = UDim2.fromOffset(16 + (i - 1) * 184, 82)
		card.Size = UDim2.fromOffset(172, 70)
		card.Parent = panel
		corner(card, 8)
		local head = label(card, slot, 12, MUTED, Enum.Font.GothamBold)
		head.Position = UDim2.fromOffset(10, 6)
		head.Size = UDim2.new(1, -20, 0, 14)
		local name = label(card, "Empty", 14, WHITE)
		name.Position = UDim2.fromOffset(10, 22)
		name.Size = UDim2.new(1, -20, 0, 20)
		local stat = label(card, Equipment.SlotNote[slot], 12, MUTED, Enum.Font.Gotham)
		stat.Position = UDim2.fromOffset(10, 44)
		stat.Size = UDim2.new(1, -20, 0, 18)
		slotCards[slot] = { Card = card, Name = name, Stat = stat }
		card.MouseButton1Click:Connect(function()
			local uid = state.Equipped[slot]
			if uid then
				if filter == "Shop" then
					filter = "All"
				end
				selected = uid
				sellArmed = nil
				EquipmentUI._refresh()
			end
		end)
	end

	-- Tabs ----------------------------------------------------------------
	local tabButtons = {}
	for i, name in TABS do
		local b = button(panel, name, ROW)
		b.Position = UDim2.fromOffset(16 + (i - 1) * 108, 160)
		b.Size = UDim2.fromOffset(100, 28)
		b.TextSize = 13
		tabButtons[name] = b
		b.MouseButton1Click:Connect(function()
			filter = name
			sellArmed = nil
			EquipmentUI._refresh()
		end)
	end

	-- List ----------------------------------------------------------------
	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(16, 196)
	list.Size = UDim2.fromOffset(262, 358)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	-- Detail pane ---------------------------------------------------------
	local detail = Instance.new("Frame")
	detail.Position = UDim2.fromOffset(290, 196)
	detail.Size = UDim2.fromOffset(274, 358)
	detail.BackgroundColor3 = ROW
	detail.Parent = panel
	corner(detail, 10)

	local dName = label(detail, "", 18, WHITE)
	dName.Position = UDim2.fromOffset(12, 8)
	dName.Size = UDim2.new(1, -24, 0, 24)
	local dSub = label(detail, "", 13, MUTED)
	dSub.Position = UDim2.fromOffset(12, 32)
	dSub.Size = UDim2.new(1, -24, 0, 16)

	local dScroll = Instance.new("ScrollingFrame")
	dScroll.Position = UDim2.fromOffset(12, 54)
	dScroll.Size = UDim2.new(1, -24, 0, 142)
	dScroll.BackgroundTransparency = 1
	dScroll.BorderSizePixel = 0
	dScroll.ScrollBarThickness = 4
	dScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	dScroll.CanvasSize = UDim2.new()
	dScroll.Parent = detail
	local dBody = label(dScroll, "", 13, WHITE, Enum.Font.Gotham)
	dBody.Size = UDim2.new(1, -8, 0, 0)
	dBody.AutomaticSize = Enum.AutomaticSize.Y
	dBody.TextWrapped = true
	dBody.TextYAlignment = Enum.TextYAlignment.Top
	dBody.RichText = true
	dBody.TextTruncate = Enum.TextTruncate.None

	local mainBtn = button(detail, "", GREEN)
	mainBtn.Position = UDim2.fromOffset(12, 204)
	mainBtn.Size = UDim2.new(1, -24, 0, 28)
	local upBtn = button(detail, "", Color3.fromRGB(70, 100, 170))
	upBtn.Position = UDim2.fromOffset(12, 237)
	upBtn.Size = UDim2.new(1, -24, 0, 28)
	upBtn.TextSize = 13
	local evoBtn = button(detail, "", Color3.fromRGB(150, 90, 200))
	evoBtn.Position = UDim2.fromOffset(12, 270)
	evoBtn.Size = UDim2.new(1, -24, 0, 28)
	evoBtn.TextSize = 13
	local lockBtn = button(detail, "Lock", Color3.fromRGB(80, 84, 110))
	lockBtn.Position = UDim2.fromOffset(12, 303)
	lockBtn.Size = UDim2.new(0.5, -16, 0, 28)
	local sellBtn = button(detail, "Sell", Color3.fromRGB(190, 80, 80))
	sellBtn.Position = UDim2.new(0.5, 4, 0, 303)
	sellBtn.Size = UDim2.new(0.5, -16, 0, 28)
	local hint = label(detail, "", 12, MUTED, Enum.Font.Gotham)
	hint.Position = UDim2.fromOffset(12, 335)
	hint.Size = UDim2.new(1, -24, 0, 18)

	-- Effect banner (upgrade = small, evolve = big gold)
	local banner = label(detail, "", 20, GOLD)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.45)
	banner.Size = UDim2.new(1, -20, 0, 40)
	banner.TextXAlignment = Enum.TextXAlignment.Center
	banner.TextStrokeTransparency = 0.3
	banner.ZIndex = 5
	banner.Visible = false
	local bannerScale = Instance.new("UIScale")
	bannerScale.Parent = banner

	local function statLines(def, lv: number): string
		local lines = {}
		local stats = Equipment.StatsOf(def, lv)
		for _, stat in Equipment.StatOrder do
			if stats[stat] then
				table.insert(lines, Equipment.StatLine(stat, stats[stat]))
			end
		end
		return table.concat(lines, "\n")
	end

	-- Difference between this item and what is worn in the same slot (green better, red worse)
	local function compareLines(def, lv: number, ownUid: string?): string
		local wornUid = state.Equipped[def.Slot]
		if wornUid == nil or wornUid == ownUid then
			return ""
		end
		local worn = byUid[wornUid]
		if not worn then
			return ""
		end
		local wornDef = Equipment.ById[worn.Id]
		local a, b = Equipment.StatsOf(def, lv), Equipment.StatsOf(wornDef, worn.Lv)
		local lines = { `<b>Compared with {wornDef.Name}:</b>` }
		for _, stat in Equipment.StatOrder do
			local d = (a[stat] or 0) - (b[stat] or 0)
			if math.abs(d) > 0.0001 then
				local col = d > 0 and "#78e68c" or "#ff7878"
				table.insert(lines, `<font color="{col}">{d > 0 and "+" or ""}{pct(d)}% {Equipment.StatNames[stat]}</font>`)
			end
		end
		if #lines == 1 then
			table.insert(lines, "Same stats.")
		end
		return table.concat(lines, "\n")
	end

	local function showEmpty(text: string)
		dName.Text = text
		dName.TextColor3 = MUTED
		dSub.Text = ""
		dBody.Text = ""
		mainBtn.Visible, upBtn.Visible, evoBtn.Visible, lockBtn.Visible, sellBtn.Visible = false, false, false, false, false
		hint.Text = ""
	end

	local function setBtn(btn, text: string, color: Color3)
		btn.Text = text
		btn.BackgroundColor3 = color
		btn.Visible = true
	end

	local function refreshDetail()
		mainBtn.Visible, upBtn.Visible, evoBtn.Visible, lockBtn.Visible, sellBtn.Visible = true, false, false, true, true
		if filter == "Shop" then
			lockBtn.Visible, sellBtn.Visible = false, false
			local lv = player:GetAttribute("PlayerLevel") or 1
			if selectedShop == "Stone1" or selectedShop == "Stone5" then
				local n = selectedShop == "Stone1" and 1 or 5
				dName.Text, dName.TextColor3 = `Enhancement Stone x{n}`, GOLD
				dSub.Text = `Material  -  you have {state.Stones}`
				dBody.Text = "Used to upgrade gear and to evolve it into a higher rarity.\n\nYou also get stones for every player level reward you claim."
				local cost = Equipment.StonePrice * n
				setBtn(mainBtn, `Buy for {cost} coins`, GREEN)
				hint.Text = "Coins are spent only when you press Buy."
				return
			end
			local def = selectedShop and Equipment.ById[selectedShop]
			if not def then
				showEmpty("Pick an item to see details")
				return
			end
			local rar = Equipment.RarityById[def.Rarity]
			dName.Text, dName.TextColor3 = def.Name, rar.Color
			dSub.Text = `{def.Rarity} {def.Slot}`
			local body = `{def.Desc}\n\n{statLines(def, 1)}`
			local cmp = compareLines(def, 1, nil)
			if cmp ~= "" then
				body ..= "\n\n" .. cmp
			end
			dBody.Text = body
			if state.Owned[def.Id] then
				setBtn(mainBtn, "Owned", GREY)
				hint.Text = "You already own this item."
			elseif lv < (def.ReqLevel or 1) then
				setBtn(mainBtn, `Need player level {def.ReqLevel}`, GREY)
				hint.Text = `You are level {lv}.`
			else
				setBtn(mainBtn, `Buy for {def.Price} coins`, GREEN)
				hint.Text = "Coins are spent only when you press Buy."
			end
			return
		end

		local item = selected and byUid[selected]
		if not item then
			showEmpty(#state.Items == 0 and "No gear yet. Reach player level 2!" or "Pick an item to see details")
			return
		end
		local def = Equipment.ById[item.Id]
		local rar = Equipment.RarityById[def.Rarity]
		local coins = (player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins") and player.leaderstats.Coins.Value) or 0
		local plv = player:GetAttribute("PlayerLevel") or 1
		dName.Text, dName.TextColor3 = def.Name .. " " .. Equipment.Stars(item.Lv), rar.Color
		dSub.Text = `{def.Rarity} {def.Slot}  -  item level {item.Lv}/{Equipment.MaxLevel}`

		local body = `{def.Desc}\n\n<b>Now:</b>\n{statLines(def, item.Lv)}`
		local cost = Equipment.UpgradeCost(def, item.Lv)
		if cost then
			body ..= `\n\n<b>At level {item.Lv + 1}:</b>\n<font color="#78e68c">{statLines(def, item.Lv + 1)}</font>`
		end
		local cmp = compareLines(def, item.Lv, item.Uid)
		if cmp ~= "" then
			body ..= "\n\n" .. cmp
		end
		local evo = Equipment.Evolutions[item.Id]
		if evo then
			local to = Equipment.ById[evo.To]
			body ..= `\n\n<b>Evolves into <font color="{hex(Equipment.RarityById[to.Rarity].Color)}">{to.Name}</font> ({to.Rarity}):</b>\nitem level {evo.ItemLevel}, player level {evo.PlayerLevel}, {evo.Coins} coins, {evo.Stones} stones. Starts at item level {Equipment.EvolveStartLevel}:\n{statLines(to, Equipment.EvolveStartLevel)}`
		end
		body ..= `\n\n<font color="{hex(MUTED)}">{Equipment.SourceText(def)}</font>`
		dBody.Text = body

		local worn = state.Equipped[def.Slot] == item.Uid
		if worn then
			setBtn(mainBtn, "Unequip", Color3.fromRGB(110, 114, 140))
		else
			setBtn(mainBtn, "Equip", GREEN)
		end

		if cost then
			local ok = coins >= cost.Coins and state.Stones >= cost.Stones
			setBtn(upBtn, `Upgrade to Lv{item.Lv + 1}: {cost.Coins} coins + {cost.Stones} stones`, ok and Color3.fromRGB(70, 100, 170) or GREY)
		else
			setBtn(upBtn, "Max item level", GREY)
		end
		if evo then
			local ready = item.Lv >= evo.ItemLevel and plv >= evo.PlayerLevel and coins >= evo.Coins and state.Stones >= evo.Stones
			setBtn(evoBtn, ready and "Evolve now!" or `Evolve (item Lv{evo.ItemLevel}, player Lv{evo.PlayerLevel})`, ready and Color3.fromRGB(150, 90, 200) or GREY)
		end

		lockBtn.Text = item.Locked and "Unlock" or "Lock"
		local value = Equipment.SellValue(def)
		if worn or item.Locked then
			sellBtn.Text, sellBtn.BackgroundColor3 = "Sell", GREY
			hint.Text = worn and "Unequip before selling." or "Locked items cannot be sold."
		elseif sellArmed == item.Uid then
			sellBtn.Text, sellBtn.BackgroundColor3 = "Tap to confirm", Color3.fromRGB(220, 70, 70)
			hint.Text = `Sells for {value} coins. Upgrades are not refunded.`
		else
			sellBtn.Text, sellBtn.BackgroundColor3 = `Sell {value}`, Color3.fromRGB(190, 80, 80)
			hint.Text = ""
		end
	end

	local function addRow(order: number, name: string, sub: string, color: Color3, picked: boolean, onClick)
		local row = Instance.new("TextButton")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, 44)
		row.BackgroundColor3 = picked and ROW_ON or ROW
		row.Text = ""
		row.Parent = list
		corner(row, 8)
		local bar = Instance.new("Frame")
		bar.Position = UDim2.fromOffset(6, 6)
		bar.Size = UDim2.fromOffset(5, 32)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.Parent = row
		corner(bar, 3)
		local t = label(row, name, 14, WHITE)
		t.Position = UDim2.fromOffset(18, 4)
		t.Size = UDim2.new(1, -26, 0, 18)
		local s = label(row, sub, 12, MUTED, Enum.Font.Gotham)
		s.Position = UDim2.fromOffset(18, 23)
		s.Size = UDim2.new(1, -26, 0, 16)
		row.MouseButton1Click:Connect(onClick)
	end

	local function refreshList()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if filter == "Shop" then
			local lv = player:GetAttribute("PlayerLevel") or 1
			local shop = {}
			for _, def in Equipment.Items do
				if def.Price then
					table.insert(shop, def)
				end
			end
			table.sort(shop, function(a, b)
				return a.Price < b.Price
			end)
			for i, n in { 1, 5 } do
				local id = `Stone{n}`
				addRow(i, `Enhancement Stone x{n}`, `{Equipment.StonePrice * n} coins  -  material`, GOLD, selectedShop == id, function()
					selectedShop = id
					EquipmentUI._refresh()
				end)
			end
			for i, def in shop do
				i += 2
				local sub = state.Owned[def.Id] and "Owned" or `{def.Price} coins  -  level {def.ReqLevel}`
				if not state.Owned[def.Id] and lv < def.ReqLevel then
					sub = `Locked until level {def.ReqLevel}`
				end
				addRow(i, def.Name, sub, Equipment.RarityById[def.Rarity].Color, selectedShop == def.Id, function()
					selectedShop = def.Id
					EquipmentUI._refresh()
				end)
			end
			return
		end
		local shown = {}
		for _, item in state.Items do
			if filter == "All" or Equipment.ById[item.Id].Slot == filter then
				table.insert(shown, item)
			end
		end
		-- Sort: rarest first, then higher item level, then name
		table.sort(shown, function(a, b)
			local da, db = Equipment.ById[a.Id], Equipment.ById[b.Id]
			local ra, rb = Equipment.RarityIndex[da.Rarity], Equipment.RarityIndex[db.Rarity]
			if ra ~= rb then
				return ra > rb
			end
			if a.Lv ~= b.Lv then
				return a.Lv > b.Lv
			end
			return da.Name < db.Name
		end)
		for i, item in shown do
			local def = Equipment.ById[item.Id]
			local sub = `{def.Rarity} {def.Slot}  Lv{item.Lv}`
			if item.Lv >= Equipment.MaxLevel and Equipment.Evolutions[item.Id] then
				sub ..= "  [can evolve]"
			end
			if state.Equipped[def.Slot] == item.Uid then
				sub ..= "  [worn]"
			end
			if item.Locked then
				sub ..= "  [locked]"
			end
			addRow(i, def.Name .. " " .. Equipment.Stars(item.Lv), sub, Equipment.RarityById[def.Rarity].Color, selected == item.Uid, function()
				selected = item.Uid
				sellArmed = nil
				EquipmentUI._refresh()
			end)
		end
		if #shown == 0 then
			local empty = label(list, "Nothing here yet.", 13, MUTED, Enum.Font.Gotham)
			empty.Size = UDim2.new(1, 0, 0, 24)
		end
	end

	function EquipmentUI._refresh()
		byUid = {}
		for _, item in state.Items do
			byUid[item.Uid] = item
		end
		if selected and not byUid[selected] then
			selected = nil
		end
		if filter ~= "Shop" and not selected then
			-- show something useful: the first worn item
			for _, slot in Equipment.Slots do
				if state.Equipped[slot] and byUid[state.Equipped[slot]] then
					selected = state.Equipped[slot]
					break
				end
			end
		end

		local b = state.Bonus
		bonusText.Text = `{Equipment.StatLine("CoinMult", b.CoinMult or 0)}   |   {Equipment.StatLine("IncomeMult", b.IncomeMult or 0)}   |   {Equipment.StatLine("JarSize", b.JarSize or 0)}`
		stonesText.Text = `Stones: {state.Stones}`
		local claimed = player:GetAttribute("PlayerClaimed") or 1
		local level, def = Equipment.NextDrop(claimed)
		nextText.Text = def and `Next gear reward: {def.Name} at player level {level}` or "You have every level-reward gear piece."

		for slot, ui in slotCards do
			local uid = state.Equipped[slot]
			local item = uid and byUid[uid]
			if item then
				local def2 = Equipment.ById[item.Id]
				ui.Name.Text = def2.Name .. " " .. Equipment.Stars(item.Lv)
				ui.Name.TextColor3 = Equipment.RarityById[def2.Rarity].Color
				ui.Stat.Text = statLines(def2, item.Lv):gsub("\n", ", ")
			else
				ui.Name.Text = "Empty"
				ui.Name.TextColor3 = MUTED
				ui.Stat.Text = Equipment.SlotNote[slot]
			end
		end
		for name, tab in tabButtons do
			tab.BackgroundColor3 = name == filter and Color3.fromRGB(70, 100, 170) or ROW
		end
		refreshList()
		refreshDetail()
	end

	mainBtn.MouseButton1Click:Connect(function()
		if filter == "Shop" then
			if selectedShop == "Stone1" or selectedShop == "Stone5" then
				actionRemote:FireServer("BuyStone", selectedShop == "Stone1" and "1" or "5")
				return
			end
			local def = selectedShop and Equipment.ById[selectedShop]
			if def and not state.Owned[def.Id] and (player:GetAttribute("PlayerLevel") or 1) >= (def.ReqLevel or 1) then
				actionRemote:FireServer("Buy", def.Id)
			end
			return
		end
		local item = selected and byUid[selected]
		if not item then
			return
		end
		local def = Equipment.ById[item.Id]
		if state.Equipped[def.Slot] == item.Uid then
			actionRemote:FireServer("Unequip", def.Slot)
		else
			actionRemote:FireServer("Equip", item.Uid)
		end
	end)
	upBtn.MouseButton1Click:Connect(function()
		if filter ~= "Shop" and selected and byUid[selected] then
			actionRemote:FireServer("Upgrade", selected)
		end
	end)
	evoBtn.MouseButton1Click:Connect(function()
		if filter ~= "Shop" and selected and byUid[selected] then
			actionRemote:FireServer("Evolve", selected)
		end
	end)
	lockBtn.MouseButton1Click:Connect(function()
		if selected and byUid[selected] then
			actionRemote:FireServer("Lock", selected)
		end
	end)
	sellBtn.MouseButton1Click:Connect(function()
		local item = selected and byUid[selected]
		if not item or item.Locked then
			return
		end
		local def = Equipment.ById[item.Id]
		if state.Equipped[def.Slot] == item.Uid then
			return
		end
		if sellArmed == item.Uid then
			sellArmed = nil
			actionRemote:FireServer("Sell", item.Uid)
		else
			sellArmed = item.Uid
			local mine = item.Uid
			task.delay(3, function()
				if sellArmed == mine then
					sellArmed = nil
					EquipmentUI._refresh()
				end
			end)
			EquipmentUI._refresh()
		end
	end)

	toggle.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)
	close.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	dataRemote.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then
			return
		end
		state = {
			Items = data.Items or {},
			Equipped = data.Equipped or {},
			Owned = data.Owned or {},
			Bonus = data.Bonus or {},
			Stones = data.Stones or 0,
		}
		EquipmentUI._refresh()
	end)
	-- Effects: upgrade = quick pop, evolve = big gold banner (ordinary vs rare presentation)
	local fxToken = 0
	fxRemote.OnClientEvent:Connect(function(kind, uid, lv)
		local evolve = kind == "Evolve"
		fxToken += 1
		local mine = fxToken
		banner.Text = evolve and "EVOLVED!" or `UPGRADED!  Lv {lv}`
		banner.TextColor3 = evolve and GOLD or GREEN
		banner.TextSize = evolve and 30 or 20
		banner.Visible = true
		bannerScale.Scale = 0.5
		TweenService:Create(bannerScale, TweenInfo.new(evolve and 0.5 or 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if evolve then
			detail.BackgroundColor3 = Color3.fromRGB(90, 70, 40)
			TweenService:Create(detail, TweenInfo.new(1.2), { BackgroundColor3 = ROW }):Play()
		end
		task.delay(evolve and 2.5 or 1.2, function()
			if fxToken == mine then
				banner.Visible = false
			end
		end)
	end)

	for _, name in { "PlayerLevel", "PlayerClaimed" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			EquipmentUI._refresh()
		end)
	end

	EquipmentUI._refresh()
	requestRemote:FireServer()
end

return EquipmentUI
'@
Overwrite-ProjectFile 'src/client/EquipmentUI.luau' $f_equipui

Info "Step 3/3: Config version + docs"
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = 'Version = "0.38.0"'; New = 'Version = "0.39.0"'; Done = 'Version = "0.39.0"' }
)

$o1 = '| 33 | - | Ideas:'
$n1 = @'
| 33 | change3.ps1 | Enhancement + Evolution (Module 39): item levels 1-10 with coins + Enhancement Stones, evolve into the next rarity (Common -> Rare, Rare -> Legendary, Epic -> Mythic), stone shop, upgrade / evolve effects |
| 34 | - | Ideas:
'@
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap'; Old = $o1; New = $n1; Done = '| 33 | change3.ps1 |' }
)

Write-Host ""
Ok "change3 complete. Studio me: level claim karo (+stones), Gear kholo, item chuno, Upgrade dabao. Shop tab me stones milte hain."