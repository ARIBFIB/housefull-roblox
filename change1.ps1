<#
 change11.ps1 - Housefull : World Architecture v1 (Module 49)
 Project folder se run karo (change10 = Missions + Facilities ke baad):
   .\change11.ps1            (dobara chalane par kuch nahi badalta)
   .\change11.ps1 -Force     (sirf NAYE files dobara likhne ke liye)

 Pehle audit (docs/WORLD_DESIGN.md me detail): game me Hub + 3 zones (Market / Park / Workshop) the, sab ek qatar me aur hard-coded.
 Region ka concept, naya tier, area banner, NPC / zone ka alag kaam aur scalable recipe missing tha. Ye module wahi bharta hai.

 Module-wise kya aata hai:
   1. Regions registry   (shared/Regions.luau)         Region -> Zones, har zone ka Kind, rang, Highlights. Map isi se banta hai.
   2. Do naye zones      (shared/World.luau, Unlocks)  Pet Meadow (34 min + Family House) aur Forge Hill (40 min + Big House), dusri qatar z = 330,
                                                       8 naye golden stars (ab kul 20), 2 naye NPC (Pip, Brak), saaf requirements.
   3. WorldExpansion     (server/Services/WorldExpansion.luau)  Naye zone builders + sadak + area tracking. WorldService me sirf chhote hooks.
                                                       Pet Meadow: Pet Shop -> Pets, Fusion Pen -> Fusion. Forge Hill: Gear Store -> Gear,
                                                       Skill Academy (terrace par) -> Skills, Great Anvil, bhatti. Dono ke layout alag.
   4. Travel rules       (WorldService)                Fast travel: zone pehli baar chal ke dekho, phir Map se Go (World.FastTravelNeedsVisit = false karo to purana).
   5. Map + banner UI    (client/WorldUI.luau)         Region sections, rang, Highlights, live "Locked: needs 12 more min + Big House", found n/m,
                                                       zone me aate hi "Pet Meadow" banner, building se Pets / Fusion / Gear / Skills panel.
   6. Version / docs     Config 0.47.0, docs/GAME_DESIGN.md roadmap, docs/WORLD_DESIGN.md (audit + naya zone kaise jodein + agle modules).

 Zaroori: Rojo folders khud naye files utha leta hai (default.project.json badalne ki zaroorat nahi).
 Overwrite hone wali file: WorldUI.luau (purani ho to; sirf change28 wale version par). Baaki sab chhote anchor patch hain, koi _backup folder nahi banta.

 Testing: Rojo se Studio me jao, Unlocks.UnlockAll = true karke test karo. Town se cross road par south jao, Park ke neeche sadak se Pet Meadow / Forge Hill.
 Map kholo: Hub + 2 region sections. Zone me jao: banner dikhe. Pet Shop / Fusion Pen / Gear Store / Skill Academy par E dabao: panel khule.
 Naye zone par pehli baar pahunchne se +100 coins, har golden star +30.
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
foreach ($need in 'src/shared/Config.luau','src/shared/World.luau','src/shared/Unlocks.luau','src/server/Services/WorldService.luau','src/client/WorldUI.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Ye script Housefull project folder se chalao. Ab ruk raha hoon."
        return
    }
}
$worldText = [System.IO.File]::ReadAllText((Join-Path $Root 'src/shared/World.luau'))
if (-not $worldText.Contains('Id = "Workshop"')) {
    Warn "World.luau me Workshop zone nahi mila (change28 wala World nahi lagta). Ab ruk raha hoon."
    return
}

# =====================================================================
# 1) Regions registry (shared)
# =====================================================================
$regions = @'
--!nonstrict
-- Regions (change11): world ka nakshaa. Shared; SERVER aur client dono padhte hain.
-- Naya zone jodne ke 4 qadam: World.luau (zone + stars + npc), Unlocks.luau (unlock),
-- yahan Info + Region, WorldExpansion.luau (builder). Baaki systems ko chhedna nahi padta.

local Regions = {}

Regions.Hub = {
	Id = "Hub",
	Name = "Town Center",
	Desc = "Jobs, coins and the coin pad",
	Accent = Color3.fromRGB(150, 220, 170),
}

-- Region = zones ka group (Map me ek section). Tier badhta hai to goals bade hote hain.
Regions.List = {
	{
		Id = "Outskirts",
		Name = "Town Outskirts",
		Blurb = "Your first trips: trade, relax and build.",
		Accent = Color3.fromRGB(255, 190, 80),
		Tier = 1,
		Zones = { "Market", "Park", "Workshop" },
	},
	{
		Id = "Frontier",
		Name = "Southern Frontier",
		Blurb = "Pets, gear and skills for bigger goals.",
		Accent = Color3.fromRGB(190, 150, 255),
		Tier = 2,
		Zones = { "Meadow", "Forge" },
	},
}

-- Kind = zone ka kaam (layout isi hisaab se alag hai). Highlights = Map me dikhne wali cheezein.
Regions.Info = {
	Market = { Kind = "Trade", Accent = Color3.fromRGB(255, 190, 80), Highlights = { "Bank", "Upgrade Stall", "Clock Tower" } },
	Park = { Kind = "Relax", Accent = Color3.fromRGB(120, 210, 130), Highlights = { "Fountain Plaza", "Pond", "Hidden stars" } },
	Workshop = { Kind = "Production", Accent = Color3.fromRGB(240, 150, 70), Highlights = { "Facility Hall", "Giant Gear", "Warehouses" } },
	Meadow = { Kind = "Companions", Accent = Color3.fromRGB(255, 150, 190), Highlights = { "Pet Shop", "Fusion Pen", "Pet Trainer" } },
	Forge = { Kind = "Gear", Accent = Color3.fromRGB(150, 175, 255), Highlights = { "Gear Store", "Skill Academy", "Great Anvil" } },
}

Regions.ById = {}
Regions.ByZone = {}
for _, region in Regions.List do
	Regions.ById[region.Id] = region
	for _, zoneId in region.Zones do
		Regions.ByZone[zoneId] = region
	end
end

function Regions.OfZone(zoneId: string)
	return Regions.ByZone[zoneId]
end

function Regions.AccentOf(zoneId: string?): Color3
	local info = zoneId and Regions.Info[zoneId]
	return info and info.Accent or Regions.Hub.Accent
end

return Regions
'@
Write-ProjectFile 'src/shared/Regions.luau' $regions

# =====================================================================
# 2) World data: zones, stars, NPCs, unlocks
# =====================================================================
Patch-ProjectFile 'src/shared/World.luau' @(
    @{ Label = 'fast travel flag'
       Old = @'
World.StarRadius = 6 -- studs
'@
       New = @'
World.StarRadius = 6 -- studs
World.FastTravelNeedsVisit = true -- zone pehli baar chal ke dekho, phir Map se teleport (false = pehle se teleport)
'@
       Done = 'World.FastTravelNeedsVisit' },
    @{ Label = 'zones'
       Old = @'
		Ground = Color3.fromRGB(150, 150, 158), Material = Enum.Material.Concrete },
}
'@
       New = @'
		Ground = Color3.fromRGB(150, 150, 158), Material = Enum.Material.Concrete },
	-- change11: dusri qatar (Row = 2), "Southern Frontier" region
	{ Id = "Meadow", Name = "Pet Meadow", Unlock = "ZoneMeadow", X = -65, Z = 330, Row = 2, Desc = "Pet Shop, a fusion pen and a friendly trainer.",
		Ground = Color3.fromRGB(150, 205, 120), Material = Enum.Material.Grass },
	{ Id = "Forge", Name = "Forge Hill", Unlock = "ZoneForge", X = 65, Z = 330, Row = 2, Desc = "Gear Store, Skill Academy and a great anvil.",
		Ground = Color3.fromRGB(125, 125, 135), Material = Enum.Material.Slate },
}
'@
       Done = 'Id = "Meadow"' },
    @{ Label = 'stars'
       Old = @'
	{ Id = "W4", Zone = "Workshop", Pos = Vector3.new(130, 2, 230) },
}
'@
       New = @'
	{ Id = "W4", Zone = "Workshop", Pos = Vector3.new(130, 2, 230) },
	{ Id = "D1", Zone = "Meadow", Pos = Vector3.new(-108, 2, 372) },
	{ Id = "D2", Zone = "Meadow", Pos = Vector3.new(-24, 2, 372) },
	{ Id = "D3", Zone = "Meadow", Pos = Vector3.new(-24, 2, 298) },
	{ Id = "D4", Zone = "Meadow", Pos = Vector3.new(-30, 2, 335) },
	{ Id = "F1", Zone = "Forge", Pos = Vector3.new(24, 2, 372) },
	{ Id = "F2", Zone = "Forge", Pos = Vector3.new(106, 2, 292) },
	{ Id = "F3", Zone = "Forge", Pos = Vector3.new(24, 2, 292) },
	{ Id = "F4", Zone = "Forge", Pos = Vector3.new(108, 2, 355) },
}
'@
       Done = 'Id = "D1"' },
    @{ Label = 'npcs'
       Old = @'
			"No debt can ever take your buildings. Relax and build!",
		},
	},
}
'@
       New = @'
			"No debt can ever take your buildings. Relax and build!",
		},
	},
	{
		Id = "Pip", Name = "Pip the Pet Trainer", Zone = "Meadow", X = -50, Z = 338,
		Shirt = Color3.fromRGB(255, 150, 190),
		Lines = {
			"Welcome to Pet Meadow! Every pet you have gives your coins a little boost.",
			"Got spare pets? The Fusion Pen turns 3 Common pets into 1 Uncommon one.",
			"Rarer fusions need more pets: 4 Uncommon, or 6 Rare. Each one costs a few coins.",
			"Psst... a golden star is hiding near the hay bales!",
		},
	},
	{
		Id = "Brak", Name = "Forge Master Brak", Zone = "Forge", X = 80, Z = 318,
		Shirt = Color3.fromRGB(150, 175, 255),
		Lines = {
			"Welcome to Forge Hill! Gear has three slots: Tool, Accessory and Charm.",
			"A Tool earns you more coins, an Accessory boosts house income, a Charm grows your Jar.",
			"Upgrade gear with coins and Enhancement Stones, then evolve it into a rarer tier.",
			"Up the terrace, the Skill Academy gives you a skill point every level from level 2.",
		},
	},
}
'@
       Done = 'Id = "Pip"' }
)

Patch-ProjectFile 'src/shared/Unlocks.luau' @(
    @{ Label = 'new zone unlocks'
       Old = @'
	{ Id = "ZoneWorkshop", Name = "Workshop Row", Desc = "Machines, crates and a giant gear.", Minutes = 28, House = 3 },
'@
       New = @'
	{ Id = "ZoneWorkshop", Name = "Workshop Row", Desc = "Machines, crates and a giant gear.", Minutes = 28, House = 3 },
	{ Id = "ZoneMeadow", Name = "Pet Meadow", Desc = "A green meadow with a pet shop and a fusion pen.", Minutes = 34, House = 3 },
	{ Id = "ZoneForge", Name = "Forge Hill", Desc = "A rocky hill with a gear store, a skill academy and a great anvil.", Minutes = 40, House = 4 },
'@
       Done = 'Id = "ZoneMeadow"' }
)

# =====================================================================
# 3) WorldExpansion (server) + WorldService hooks
# =====================================================================
$expansion = @'
--!nonstrict
-- WorldExpansion (change11): naye zones (Pet Meadow, Forge Hill), unke roads aur "area" tracking.
-- WorldService apne helpers ("kit") yahan bhejta hai: { make, box, vcyl, billboard, addPrompt, openPanelFor, tree, stall, GY }.
-- Naya zone jodna: WorldExpansion.Builders[zoneId] = function(model, zone, kit) ... end

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)

local WorldExpansion = {}
WorldExpansion.Builders = {}

local STONE = Color3.fromRGB(190, 180, 160)
local WOOD = Color3.fromRGB(150, 110, 75)

-- ---------------------------------------------------------------
-- Chhote helpers
-- ---------------------------------------------------------------
-- Gol baar (fence). gapIndex wali jagah rail nahi lagti = darwaza.
local function fenceRing(kit, parent: Instance, cx: number, cz: number, radius: number, posts: number, gapIndex: number)
	local points = {}
	for i = 0, posts - 1 do
		local a = i / posts * math.pi * 2
		points[i] = Vector3.new(cx + math.cos(a) * radius, 0, cz + math.sin(a) * radius)
		kit.box(parent, "FencePost", 0.8, 3.5, 0.8, points[i].X, points[i].Z, WOOD, Enum.Material.Wood)
	end
	for i = 0, posts - 1 do
		if i ~= gapIndex then
			local p1 = points[i]
			local p2 = points[(i + 1) % posts]
			for _, h in { 1.2, 2.6 } do
				local a = Vector3.new(p1.X, kit.GY + h, p1.Z)
				local b = Vector3.new(p2.X, kit.GY + h, p2.Z)
				kit.make(parent, "FenceRail", Vector3.new(0.35, 0.35, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), WOOD, Enum.Material.Wood)
			end
		end
	end
end

local function rock(kit, parent: Instance, x: number, z: number, size: number, yaw: number)
	local color = Color3.fromRGB(105, 108, 118)
	kit.make(parent, "Rock", Vector3.new(size, size * 0.8, size * 0.9), CFrame.new(x, kit.GY + size * 0.4, z) * CFrame.Angles(0, yaw, 0), color, Enum.Material.Slate)
	kit.make(parent, "RockTop", Vector3.new(size * 0.6, size * 0.5, size * 0.55), CFrame.new(x + size * 0.1, kit.GY + size * 0.8 + size * 0.2, z) * CFrame.Angles(0, yaw + 0.6, 0), Color3.fromRGB(120, 124, 134), Enum.Material.Slate)
end

local function lantern(kit, parent: Instance, x: number, z: number)
	kit.box(parent, "LanternPole", 0.5, 6, 0.5, x, z, Color3.fromRGB(60, 60, 68), Enum.Material.Metal)
	local bulb = kit.make(parent, "LanternBulb", Vector3.new(1.4, 1.4, 1.4), Vector3.new(x, kit.GY + 6.6, z), Color3.fromRGB(255, 200, 110), Enum.Material.Neon, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Range = 14
	light.Brightness = 0.8
	light.Parent = bulb
end

-- ---------------------------------------------------------------
-- Pet Meadow: khuli hari jagah, gol fence, pet shop (Pets) + Fusion Pen (Fusion)
-- ---------------------------------------------------------------
WorldExpansion.Builders.Meadow = function(model: Instance, zone, kit)
	local GY = kit.GY
	local cx, cz = zone.X, zone.Z

	-- Pathar ke qadam: arch se shop tak
	for i = 0, 8 do
		local sway = if i % 2 == 0 then -0.8 else 0.8
		kit.box(model, "StepStone", 3.2, 0.2, 3.2, cx + sway, cz - 38 + i * 7, STONE, Enum.Material.Slate)
	end

	-- Pet Shop (peeche, arch ki taraf muun)
	local shopZ = cz + 37
	local frontZ = shopZ - 7
	local shop = kit.box(model, "PetShop", 26, 11, 14, cx, shopZ, Color3.fromRGB(255, 205, 220), Enum.Material.SmoothPlastic)
	kit.make(model, "ShopRoof", Vector3.new(28, 1, 16), Vector3.new(cx, GY + 11.5, shopZ), Color3.fromRGB(230, 110, 150), Enum.Material.SmoothPlastic)
	kit.make(model, "ShopDoor", Vector3.new(5, 8, 0.4), Vector3.new(cx, GY + 4, frontZ - 0.2), Color3.fromRGB(150, 90, 110), Enum.Material.Wood)
	for i = 0, 4 do
		local stripe = if i % 2 == 0 then Color3.fromRGB(255, 120, 160) else Color3.fromRGB(255, 255, 255)
		kit.make(model, "Awning", Vector3.new(5.6, 0.4, 3.5), Vector3.new(cx - 11.2 + i * 5.6, GY + 8.8, frontZ - 1.7), stripe, Enum.Material.SmoothPlastic)
	end
	kit.billboard(shop, "Pet Shop", 10.5, 180, Color3.fromRGB(255, 220, 120))
	kit.addPrompt(shop, "Open Pets", "Pet Shop", kit.openPanelFor("Pets", "Pets"))

	-- Pet displays: pedestal par rang-birangi pets
	local petColors = { Color3.fromRGB(255, 170, 190), Color3.fromRGB(255, 225, 120), Color3.fromRGB(150, 200, 255), Color3.fromRGB(160, 230, 160) }
	for i, x in { cx - 14, cx - 9, cx + 9, cx + 14 } do
		kit.vcyl(model, "Pedestal", 3, 1.2, x, GY + 0.6, frontZ - 4, STONE, Enum.Material.Marble)
		kit.make(model, "PetDisplay", Vector3.new(2.2, 2.2, 2.2), Vector3.new(x, GY + 2.5, frontZ - 4), petColors[i], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end

	-- Fusion Pen: gol fence, beech me chamakta pad
	local px, pz = cx - 30, cz - 20
	fenceRing(kit, model, px, pz, 11, 14, 0)
	local pad = kit.vcyl(model, "FusionPad", 9, 0.6, px, GY + 0.3, pz, Color3.fromRGB(190, 150, 255), Enum.Material.Neon)
	local orb = kit.make(model, "FusionOrb", Vector3.new(2.4, 2.4, 2.4), Vector3.new(px, GY + 3.6, pz), Color3.fromRGB(230, 200, 255), Enum.Material.Neon, Enum.PartType.Ball)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(200, 160, 255)
	glow.Range = 16
	glow.Parent = orb
	kit.billboard(pad, "Fusion Pen", 6, 180, Color3.fromRGB(230, 200, 255))
	kit.addPrompt(pad, "Open Fusion", "Fusion Pen", kit.openPanelFor("Fusion", "Fusion"))

	-- Chhota talaab + phool
	local wx, wz = cx + 30, cz - 15
	local pond = kit.vcyl(model, "PetPond", 16, 0.4, wx, GY + 0.1, wz, Color3.fromRGB(90, 170, 235), Enum.Material.SmoothPlastic)
	pond.Transparency = 0.25
	local flowerColors = { Color3.fromRGB(255, 110, 140), Color3.fromRGB(255, 220, 90), Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 255, 255) }
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		kit.box(model, "Flower", 1.6, 0.9, 1.6, wx + math.cos(a) * 10.5, wz + math.sin(a) * 10.5, flowerColors[(i % 4) + 1], Enum.Material.Grass)
	end

	-- Bhoose ke gathe + ped
	kit.box(model, "HayBale", 3.5, 2.5, 2.5, cx + 37, cz + 8, Color3.fromRGB(225, 195, 100), Enum.Material.Fabric)
	kit.box(model, "HayBale", 3.5, 2.5, 2.5, cx + 41, cz + 8, Color3.fromRGB(225, 195, 100), Enum.Material.Fabric)
	kit.box(model, "HayBale", 3.5, 2.5, 2.5, cx + 39, cz + 8, Color3.fromRGB(215, 185, 90), Enum.Material.Fabric).Position += Vector3.new(0, 2.5, 0)
	for _, p in { { cx - 45, cz + 22 }, { cx - 45, cz + 6 }, { cx + 45, cz + 25 }, { cx + 47, cz - 12 } } do
		kit.tree(model, p[1], p[2])
	end
end

-- ---------------------------------------------------------------
-- Forge Hill: pathreela unchai, seedhiyan, Gear Store (Equipment) + Skill Academy (Skills) + Great Anvil
-- ---------------------------------------------------------------
WorldExpansion.Builders.Forge = function(model: Instance, zone, kit)
	local GY = kit.GY
	local cx, cz = zone.X, zone.Z
	local slate = Color3.fromRGB(95, 100, 112)

	-- Pathar ka raasta + lantern
	kit.make(model, "ForgePath", Vector3.new(8, 0.2, 64), Vector3.new(cx, GY + 0.1, cz - 18), Color3.fromRGB(150, 145, 140), Enum.Material.Cobblestone)
	for _, z in { cz - 35, cz - 20, cz - 5, cz + 10 } do
		lantern(kit, model, cx - 6, z)
		lantern(kit, model, cx + 6, z)
	end

	-- Gear Store (left): pathar ka hall, deewar par dhaalen, bahar talwar rack
	local gx, gz = cx - 27, cz - 22
	local store = kit.box(model, "GearStore", 24, 11, 14, gx, gz, Color3.fromRGB(140, 120, 105), Enum.Material.Brick)
	kit.make(model, "StoreRoof", Vector3.new(26, 1, 16), Vector3.new(gx, GY + 11.5, gz), Color3.fromRGB(70, 60, 60), Enum.Material.Slate)
	kit.make(model, "StoreDoor", Vector3.new(5, 8, 0.4), Vector3.new(gx, GY + 4, gz - 7.2), Color3.fromRGB(70, 55, 45), Enum.Material.Wood)
	for _, sx in { gx - 7, gx + 7 } do
		kit.make(model, "Shield", Vector3.new(0.5, 3.4, 3.4), CFrame.new(sx, GY + 7, gz - 7.3) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(190, 70, 70), Enum.Material.Metal, Enum.PartType.Cylinder)
		kit.make(model, "ShieldBoss", Vector3.new(0.7, 1.2, 1.2), CFrame.new(sx, GY + 7, gz - 7.5) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 210, 90), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	for _, rx in { gx - 9, gx + 9 } do
		kit.box(model, "RackPost", 0.4, 5, 0.4, rx - 1.7, gz - 11, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
		kit.box(model, "RackPost", 0.4, 5, 0.4, rx + 1.7, gz - 11, Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
		kit.make(model, "RackBar", Vector3.new(3.8, 0.4, 0.4), Vector3.new(rx, GY + 4.6, gz - 11), Color3.fromRGB(90, 70, 55), Enum.Material.Wood)
		for j = -1, 1 do
			kit.make(model, "SwordBlade", Vector3.new(0.35, 3.4, 0.12), Vector3.new(rx + j * 0.9, GY + 2.7, gz - 11), Color3.fromRGB(215, 220, 230), Enum.Material.Metal)
			kit.make(model, "SwordHilt", Vector3.new(1, 0.3, 0.2), Vector3.new(rx + j * 0.9, GY + 4.5, gz - 11), Color3.fromRGB(255, 200, 80), Enum.Material.Metal)
		end
	end
	kit.billboard(store, "Gear Store", 9.5, 180, Color3.fromRGB(255, 220, 120))
	kit.addPrompt(store, "Open Gear", "Gear Store", kit.openPanelFor("Equipment", "Equipment"))

	-- Terrace + seedhiyan (3 qadam, har ek 1 stud uncha)
	local tz = cz + 36
	kit.box(model, "Terrace", 56, 3, 22, cx, tz, slate, Enum.Material.Slate)
	for i = 1, 3 do
		kit.box(model, "Step", 14, i, 3, cx, cz + 14.5 + i * 3, Color3.fromRGB(135, 138, 148), Enum.Material.Slate)
	end

	-- Skill Academy: terrace ke upar
	local ay = GY + 3
	local academy = kit.make(model, "SkillAcademy", Vector3.new(16, 14, 12), Vector3.new(cx, ay + 7, tz + 3), Color3.fromRGB(110, 120, 190), Enum.Material.SmoothPlastic)
	kit.make(model, "AcademyRoof", Vector3.new(18, 1, 14), Vector3.new(cx, ay + 14.5, tz + 3), Color3.fromRGB(60, 65, 120), Enum.Material.Slate)
	kit.make(model, "AcademyDoor", Vector3.new(5, 8, 0.4), Vector3.new(cx, ay + 4, tz - 3.2), Color3.fromRGB(70, 55, 45), Enum.Material.Wood)
	kit.make(model, "AcademyDome", Vector3.new(6, 6, 6), Vector3.new(cx, ay + 17, tz + 3), Color3.fromRGB(190, 210, 255), Enum.Material.Neon, Enum.PartType.Ball)
	kit.billboard(academy, "Skill Academy", 11.5, 200, Color3.fromRGB(255, 220, 120))
	kit.addPrompt(academy, "Open Skills", "Skill Academy", kit.openPanelFor("Skills", "Skills"))

	-- Great Anvil (landmark)
	local ax, az = cx + 27, cz - 18
	local dark = Color3.fromRGB(55, 58, 66)
	kit.make(model, "AnvilBase", Vector3.new(6, 4, 5), Vector3.new(ax, GY + 2, az), dark, Enum.Material.Metal)
	kit.make(model, "AnvilWaist", Vector3.new(3, 2, 3.2), Vector3.new(ax, GY + 5, az), dark, Enum.Material.Metal)
	local top = kit.make(model, "AnvilTop", Vector3.new(11, 2.4, 5), Vector3.new(ax, GY + 7.2, az), Color3.fromRGB(75, 78, 88), Enum.Material.Metal)
	kit.make(model, "AnvilHeat", Vector3.new(7, 0.3, 1.2), Vector3.new(ax, GY + 8.55, az), Color3.fromRGB(255, 120, 40), Enum.Material.Neon)
	kit.billboard(top, "Great Anvil", 5, 180)

	-- Bhatti (furnace) + chimney
	local fx, fz = cx + 39, cz + 8
	local furnace = kit.box(model, "Furnace", 9, 10, 8, fx, fz, Color3.fromRGB(70, 60, 58), Enum.Material.Brick)
	local fire = kit.make(model, "FurnaceGlow", Vector3.new(0.4, 4, 5), Vector3.new(fx - 4.6, GY + 3.5, fz), Color3.fromRGB(255, 130, 40), Enum.Material.Neon)
	local fireLight = Instance.new("PointLight")
	fireLight.Color = Color3.fromRGB(255, 140, 60)
	fireLight.Range = 18
	fireLight.Parent = fire
	kit.make(model, "Chimney", Vector3.new(2.5, 6, 2.5), Vector3.new(fx, GY + 13, fz), Color3.fromRGB(60, 55, 55), Enum.Material.Brick)
	kit.billboard(furnace, "The Forge", 8, 160)

	-- Chattane (pahaadi ehsaas)
	rock(kit, model, cx - 45, cz + 5, 8, 0.4)
	rock(kit, model, cx + 47, cz - 12, 9, 1.1)
	rock(kit, model, cx + 43, cz + 45, 7, 2.0)
	rock(kit, model, cx - 46, cz - 18, 6, 0.9)
end

-- ---------------------------------------------------------------
-- Roads: neeche ki dusri qatar ke liye zameen + sadak
-- kit = { make, box, strip, GY }. strip(name, size, x, z) WorldService ka road helper hai.
-- ---------------------------------------------------------------
function WorldExpansion.BuildRoads(world: Instance, kit)
	-- Baseplate (z 256 tak) ke aage ki zameen. Zone ground se 0.1 neeche, taake z-fight na ho.
	kit.make(world, "SouthLand", Vector3.new(400, 1, 160), Vector3.new(0, kit.GY - 0.6, 320), Color3.fromRGB(105, 160, 85), Enum.Material.Grass)
	kit.strip("SouthRoad", Vector3.new(12, 0.3, 24), 0, 251)
	kit.strip("SouthCross", Vector3.new(150, 0.3, 10), 0, 262)
	for _, zone in World.Zones do
		if (zone.Row or 1) == 2 then
			kit.strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 16), zone.X, 274)
		end
	end
end

-- ---------------------------------------------------------------
-- Area tracking: player kis jagah hai (client banner dikhata hai)
-- Attributes: Area = naam, AreaZone = zone Id ("" agar zone me nahi)
-- ---------------------------------------------------------------
function WorldExpansion.UpdateArea(player: Player, pos: Vector3)
	local half = World.ZoneSize / 2
	local areaName = if pos.Z < 125 then "Town Center" else "Roads"
	local areaZone = ""
	for _, zone in World.Zones do
		if math.abs(pos.X - zone.X) <= half and math.abs(pos.Z - zone.Z) <= half then
			areaName = zone.Name
			areaZone = zone.Id
			break
		end
	end
	if player:GetAttribute("Area") ~= areaName then
		player:SetAttribute("AreaZone", areaZone)
		player:SetAttribute("Area", areaName)
	end
end

return WorldExpansion
'@
Write-ProjectFile 'src/server/Services/WorldExpansion.luau' $expansion

Patch-ProjectFile 'src/server/Services/WorldService.luau' @(
    @{ Label = 'require'
       Old = @'
local UnlockService = require(script.Parent.UnlockService)
'@
       New = @'
local UnlockService = require(script.Parent.UnlockService)
local WorldExpansion = require(script.Parent.WorldExpansion)
'@
       Done = 'WorldExpansion = require' },
    @{ Label = 'zone builders'
       Old = @'
	elseif zone.Id == "Workshop" then
		buildWorkshop(model, zone)
	end
'@
       New = @'
	elseif zone.Id == "Workshop" then
		buildWorkshop(model, zone)
	else
		-- change11: naye zones WorldExpansion.Builders se (Pet Meadow, Forge Hill ...)
		local build = WorldExpansion.Builders[zone.Id]
		if build then
			build(model, zone, { make = make, box = box, vcyl = vcyl, billboard = billboard, addPrompt = addPrompt, openPanelFor = openPanelFor, tree = tree, stall = stall, GY = GY })
		end
	end
'@
       Done = 'WorldExpansion.Builders[zone.Id]' },
    @{ Label = 'roads'
       Old = @'
	for _, zone in World.Zones do
		strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 14), zone.X, 135)
	end
'@
       New = @'
	for _, zone in World.Zones do
		if (zone.Row or 1) == 1 then
			strip("Connector_" .. zone.Id, Vector3.new(10, 0.3, 14), zone.X, 135)
		end
	end
	WorldExpansion.BuildRoads(world, { make = make, strip = strip, GY = GY }) -- change11: dusri qatar ki zameen + sadak
'@
       Done = 'WorldExpansion.BuildRoads' },
    @{ Label = 'signpost'
       Old = @'
label.Text = "NEW AREAS\nSunny Market  <--\nLakeside Park  v\nWorkshop Row  -->"
'@
       New = @'
label.Text = "NEW AREAS\nSunny Market  <--\nLakeside Park  v\nWorkshop Row  -->\nSouth: Meadow + Forge"
'@
       Done = 'South: Meadow + Forge' },
    @{ Label = 'fast travel rule'
       Old = @'
			target = World.ZoneSpawn(zone)
'@
       New = @'
			local rec = record(player)
			if World.FastTravelNeedsVisit and not (rec and rec.Zones[zone.Id]) then
				notify(player, `Walk to {zone.Name} once to unlock fast travel there.`)
				return
			end
			target = World.ZoneSpawn(zone)
'@
       Done = 'World.FastTravelNeedsVisit and not' },
    @{ Label = 'area tracking'
       Old = @'
					checkStars(player, w, pos)
					if tick % 2 == 0 then
'@
       New = @'
					checkStars(player, w, pos)
					WorldExpansion.UpdateArea(player, pos)
					if tick % 2 == 0 then
'@
       Done = 'WorldExpansion.UpdateArea' }
)

# =====================================================================
# 4) Map + area banner (client)
# =====================================================================
$worldUi = @'
--!nonstrict
-- WorldUI (change28, change11 me bada): Map panel region ke hisaab se (rang, requirements, "visited" halat),
-- area banner (kaunsi jagah me aaye), NPC dialogue, golden stars chhupana, building se panel kholna.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local World = require(ReplicatedStorage.Shared.World)
local Regions = require(ReplicatedStorage.Shared.Regions)
local Unlocks = require(ReplicatedStorage.Shared.Unlocks)
local Progression = require(ReplicatedStorage.Shared.Progression)

local WorldUI = {}

local DARK = Color3.fromRGB(20, 20, 20)
local ROW_HEIGHT = 50
local ZONE_ROW_HEIGHT = 74

-- Building se kholne wale panels. panel nahi diya to us gui ka pehla Frame (MenuBar jaisa).
local PANELS = {
	Bank = { gui = "HousefullBank", panel = "BankPanel" },
	Facilities = { gui = "HousefullFacilities", panel = "FacilityPanel" },
	Upgrades = { gui = "HousefullUpgrades", panel = "UpgradePanel" },
	Pets = { gui = "HousefullPets" },
	Fusion = { gui = "HousefullFusion", panel = "FusionPanel" },
	Equipment = { gui = "HousefullEquipment", panel = "EquipPanel" },
	Skills = { gui = "HousefullSkills", panel = "SkillPanel" },
}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Theme.Font.Bold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function setEnabled(btn, enabled: boolean, color: Color3)
	btn.Active = enabled
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = enabled and color or Theme.Colors.Neutral
	btn.TextTransparency = enabled and 0 or 0.45
end

function WorldUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("WorldState")
	local requestRemote = remotes:WaitForChild("WorldRequest")
	local actionRemote = remotes:WaitForChild("WorldAction")
	local dialogueRemote = remotes:WaitForChild("WorldDialogue")
	local openRemote = remotes:WaitForChild("WorldOpen")
	local unlockRemote = remotes:WaitForChild("UnlockState")
	local playerGui = player:WaitForChild("PlayerGui")

	-- ---------- Map panel ----------
	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullWorld"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = playerGui

	-- MenuBar is button ko apni bar me le jayega (Unlocks ye button Sunny Market unlock hone tak chhupata hai)
	local toggle = Instance.new("TextButton")
	toggle.Text = "Map"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = DARK
	toggle.BackgroundColor3 = Color3.fromRGB(150, 220, 170)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "WorldPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(430, 540)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	-- Phone par chhota ho jaye
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(view.X / 470, view.Y / 580), 0.5, 1)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "World Map", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.6, 0, 0, 30)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.Text = "X"
	close.Font = Theme.Font.Bold
	close.TextSize = 16
	close.TextColor3 = DARK
	close.BackgroundColor3 = Theme.Colors.Bad
	close.Parent = panel
	corner(close, 8)

	local stats = label(panel, "", 13, Theme.Colors.Accent)
	stats.Position = UDim2.fromOffset(16, 46)
	stats.Size = UDim2.new(1, -32, 0, 20)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(10, 72)
	scroll.Size = UDim2.new(1, -20, 1, -82)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = scroll

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- Section header (region ka naam, rang wali patti, "found n/m")
	local function header(text: string, blurb: string, accent: Color3)
		local head = Instance.new("Frame")
		head.LayoutOrder = nextOrder()
		head.Size = UDim2.new(1, -8, 0, 38)
		head.BackgroundTransparency = 1
		head.Parent = scroll

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 4, 1, -6)
		bar.Position = UDim2.fromOffset(0, 3)
		bar.BackgroundColor3 = accent
		bar.BorderSizePixel = 0
		bar.Parent = head
		corner(bar, 2)

		local name = label(head, text, 16, accent, Theme.Font.Black)
		name.Position = UDim2.fromOffset(12, 2)
		name.Size = UDim2.new(1, -90, 0, 20)

		local sub = label(head, blurb, 11, Theme.Colors.Muted, Theme.Font.Regular)
		sub.Position = UDim2.fromOffset(12, 21)
		sub.Size = UDim2.new(1, -90, 0, 14)

		local count = label(head, "", 12, Theme.Colors.Muted, Theme.Font.Bold)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.new(1, 0, 0, 4)
		count.Size = UDim2.fromOffset(80, 18)
		return count
	end

	local function makeRow(height: number, accent: Color3?)
		local row = Instance.new("Frame")
		row.LayoutOrder = nextOrder()
		row.Size = UDim2.new(1, -8, 0, height)
		row.BackgroundColor3 = Theme.Colors.PanelAlt
		row.Parent = scroll
		corner(row, 10)
		if accent then
			local edge = Instance.new("Frame")
			edge.Size = UDim2.new(0, 4, 1, -16)
			edge.Position = UDim2.fromOffset(0, 8)
			edge.BackgroundColor3 = accent
			edge.BorderSizePixel = 0
			edge.Parent = row
			corner(edge, 2)
		end
		return row
	end

	local function goButton(row, entryId: string)
		local go = Instance.new("TextButton")
		go.AnchorPoint = Vector2.new(1, 0.5)
		go.Position = UDim2.new(1, -8, 0.5, 0)
		go.Size = UDim2.fromOffset(76, 36)
		go.Text = "Go"
		go.Font = Theme.Font.Bold
		go.TextSize = 14
		go.TextColor3 = DARK
		go.Parent = row
		corner(go, 8)

		local busyUntil = 0
		go.Activated:Connect(function()
			if not go.Active or os.clock() < busyUntil then
				return
			end
			busyUntil = os.clock() + 1.5
			actionRemote:FireServer("Go", entryId)
			panel.Visible = false
		end)
		return go
	end

	-- Hub: Home + Town
	header(Regions.Hub.Name, "Start here. Home and town are always open.", Regions.Hub.Accent)
	for _, entry in {
		{ Id = "Home", Name = "My House", Sub = "Go back to your plot" },
		{ Id = "Town", Name = "Town Center", Sub = Regions.Hub.Desc },
	} do
		local row = makeRow(ROW_HEIGHT, Regions.Hub.Accent)
		local name = label(row, entry.Name, 15, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(14, 6)
		name.Size = UDim2.new(1, -110, 0, 20)
		local sub = label(row, entry.Sub, 12, Theme.Colors.Muted, Theme.Font.Regular)
		sub.Position = UDim2.fromOffset(14, 27)
		sub.Size = UDim2.new(1, -110, 0, 18)
		local go = goButton(row, entry.Id)
		setEnabled(go, true, Theme.Colors.Good)
	end

	-- Regions + zones (data Regions.luau / World.luau se)
	local regionCounts = {} -- [regionId] = count label
	local zoneRows = {} -- [zoneId] = { zone, sub, hint, go }
	for _, region in Regions.List do
		regionCounts[region.Id] = header(region.Name, region.Blurb, region.Accent)
		for _, zoneId in region.Zones do
			local zone = World.ZoneById[zoneId]
			if zone then
				local info = Regions.Info[zoneId]
				local accent = info and info.Accent or region.Accent
				local row = makeRow(ZONE_ROW_HEIGHT, accent)

				local name = label(row, `{zone.Name}  ·  {info and info.Kind or "Area"}`, 15, Theme.Colors.Text)
				name.Position = UDim2.fromOffset(14, 5)
				name.Size = UDim2.new(1, -110, 0, 20)

				local sub = label(row, zone.Desc, 12, Theme.Colors.Muted, Theme.Font.Regular)
				sub.Position = UDim2.fromOffset(14, 27)
				sub.Size = UDim2.new(1, -110, 0, 18)

				local hint = label(row, info and table.concat(info.Highlights, "  ·  ") or "", 11, accent, Theme.Font.Bold)
				hint.Position = UDim2.fromOffset(14, 48)
				hint.Size = UDim2.new(1, -110, 0, 16)

				local go = goButton(row, zone.Id)
				zoneRows[zone.Id] = { zone = zone, region = region, sub = sub, hint = hint, go = go }
			end
		end
	end

	local state = nil
	local unlockState = nil -- UnlockService ka state: { Playtime, House, Done }

	local function zoneOpen(zone): boolean
		return Unlocks.UnlockAll or player:GetAttribute("Unlocked_" .. zone.Unlock) == true
	end

	local function visited(zone): boolean
		return state ~= nil and state.Zones[zone.Id] == true
	end

	-- "Locked: Needs 12 min of play + Family House"
	local function requirementText(zone): string
		local def = Unlocks.ById[zone.Unlock]
		if not def then
			return "Locked"
		end
		local parts = {}
		local secs, houseShort = def.Minutes * 60, true
		if unlockState then
			secs, houseShort = Unlocks.Remaining(def, unlockState.Playtime, unlockState.House)
		end
		if secs > 0 then
			table.insert(parts, `{math.ceil(secs / 60)} more min of play`)
		end
		if houseShort then
			table.insert(parts, `{Progression.LevelDef(def.House).Name} house`)
		end
		if #parts == 0 then
			return "Locked: almost there..."
		end
		return "Locked: needs " .. table.concat(parts, " + ")
	end

	local function render()
		for _, r in zoneRows do
			local zone = r.zone
			if zoneOpen(zone) then
				if visited(zone) then
					r.sub.Text = zone.Desc
					r.sub.TextColor3 = Theme.Colors.Muted
					r.go.Text = "Go"
					setEnabled(r.go, true, Theme.Colors.Good)
				elseif World.FastTravelNeedsVisit then
					r.sub.Text = "Open! Walk there once to unlock fast travel."
					r.sub.TextColor3 = Theme.Colors.Accent
					r.go.Text = "Walk"
					setEnabled(r.go, false, Theme.Colors.Good)
				else
					r.sub.Text = `{zone.Desc} (not visited yet)`
					r.sub.TextColor3 = Theme.Colors.Muted
					r.go.Text = "Go"
					setEnabled(r.go, true, Theme.Colors.Good)
				end
			else
				r.sub.Text = requirementText(zone)
				r.sub.TextColor3 = Theme.Colors.Bad
				r.go.Text = "Locked"
				setEnabled(r.go, false, Theme.Colors.Good)
			end
		end

		for _, region in Regions.List do
			local found = 0
			for _, zoneId in region.Zones do
				local zone = World.ZoneById[zoneId]
				if zone and visited(zone) then
					found += 1
				end
			end
			regionCounts[region.Id].Text = `{found}/{#region.Zones} found`
		end

		if state then
			local stars, zones = 0, 0
			for _ in state.Stars do
				stars += 1
			end
			for _ in state.Zones do
				zones += 1
			end
			stats.Text = `Golden stars: {stars}/{state.TotalStars}    Areas found: {zones}/{#World.Zones}`
		else
			stats.Text = ""
		end
	end

	-- ---------- Golden stars: jo mil chuke unhe chhupao ----------
	local function applyStar(part)
		local id = part:GetAttribute("StarId")
		local found = state ~= nil and id ~= nil and state.Stars[id] == true
		part.LocalTransparencyModifier = found and 1 or 0
		for _, child in part:GetChildren() do
			if child:IsA("Light") then
				child.Enabled = not found
			end
		end
	end

	local function applyAllStars()
		for _, part in CollectionService:GetTagged("WorldStar") do
			applyStar(part)
		end
	end
	CollectionService:GetInstanceAddedSignal("WorldStar"):Connect(applyStar)

	stateRemote.OnClientEvent:Connect(function(newState)
		if type(newState) ~= "table" or type(newState.Zones) ~= "table" or type(newState.Stars) ~= "table" then
			return
		end
		state = newState
		render()
		applyAllStars()
	end)

	unlockRemote.OnClientEvent:Connect(function(s)
		if type(s) ~= "table" or type(s.Playtime) ~= "number" or type(s.House) ~= "number" then
			return
		end
		unlockState = s
		render()
	end)

	-- Unlock attributes badlen to rows update
	for _, zone in World.Zones do
		player:GetAttributeChangedSignal("Unlocked_" .. zone.Unlock):Connect(render)
	end

	-- ---------- Area banner: "Entering: Pet Meadow" ----------
	local areaGui = Instance.new("ScreenGui")
	areaGui.Name = "HousefullArea"
	areaGui.ResetOnSpawn = false
	areaGui.DisplayOrder = 5
	areaGui.Parent = playerGui

	local pill = Instance.new("Frame")
	pill.Name = "NoPolish"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 70)
	pill.Size = UDim2.fromOffset(280, 40)
	pill.BackgroundColor3 = Theme.Colors.Panel
	pill.BackgroundTransparency = 1
	pill.Visible = false
	pill.Parent = areaGui
	corner(pill, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Transparency = 1
	stroke.Parent = pill

	local areaText = Instance.new("TextLabel")
	areaText.BackgroundTransparency = 1
	areaText.Size = UDim2.fromScale(1, 1)
	areaText.Font = Theme.Font.Black
	areaText.TextSize = 18
	areaText.TextTransparency = 1
	areaText.Parent = pill

	local areaToken = 0
	local function showArea()
		local name = player:GetAttribute("Area")
		if type(name) ~= "string" or name == "" or name == "Roads" then
			return
		end
		local zoneId = player:GetAttribute("AreaZone")
		local accent = Regions.AccentOf(type(zoneId) == "string" and zoneId ~= "" and zoneId or nil)
		areaToken += 1
		local mine = areaToken
		areaText.Text = name
		areaText.TextColor3 = accent
		stroke.Color = accent
		pill.Visible = true
		local fadeIn = TweenInfo.new(0.25)
		TweenService:Create(pill, fadeIn, { BackgroundTransparency = 0.1 }):Play()
		TweenService:Create(stroke, fadeIn, { Transparency = 0 }):Play()
		TweenService:Create(areaText, fadeIn, { TextTransparency = 0 }):Play()
		task.delay(2.6, function()
			if areaToken ~= mine then
				return
			end
			local fadeOut = TweenInfo.new(0.5)
			TweenService:Create(pill, fadeOut, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(stroke, fadeOut, { Transparency = 1 }):Play()
			TweenService:Create(areaText, fadeOut, { TextTransparency = 1 }):Play()
			task.delay(0.55, function()
				if areaToken == mine then
					pill.Visible = false
				end
			end)
		end)
	end
	player:GetAttributeChangedSignal("Area"):Connect(showArea)

	-- ---------- Building se panel kholna ----------
	openRemote.OnClientEvent:Connect(function(name)
		local info = type(name) == "string" and PANELS[name] or nil
		local g = info and playerGui:FindFirstChild(info.gui)
		local target = g and ((info.panel and g:FindFirstChild(info.panel)) or g:FindFirstChildOfClass("Frame"))
		if target then
			target.Visible = true -- MenuBar baqi panels khud band kar deta hai
		end
	end)

	-- ---------- NPC dialogue ----------
	local dialogueGui = Instance.new("ScreenGui")
	dialogueGui.Name = "HousefullDialogue"
	dialogueGui.ResetOnSpawn = false
	dialogueGui.DisplayOrder = 8
	dialogueGui.Parent = playerGui

	local box = Instance.new("TextButton")
	box.Name = "NoPolish" -- hover/scale effect nahi chahiye
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, -130)
	box.Size = UDim2.fromOffset(420, 112)
	box.BackgroundColor3 = Theme.Colors.Panel
	box.BackgroundTransparency = 0.05
	box.Text = ""
	box.AutoButtonColor = false
	box.Visible = false
	box.Parent = dialogueGui
	corner(box, 12)

	local npcName = label(box, "", 16, Theme.Colors.Accent, Theme.Font.Black)
	npcName.Position = UDim2.fromOffset(14, 8)
	npcName.Size = UDim2.new(1, -90, 0, 22)

	local counter = label(box, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
	counter.TextXAlignment = Enum.TextXAlignment.Right
	counter.Position = UDim2.new(1, -74, 0, 10)
	counter.Size = UDim2.fromOffset(60, 18)

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Font = Theme.Font.Regular
	text.TextSize = 16
	text.TextColor3 = Theme.Colors.Text
	text.Position = UDim2.fromOffset(14, 34)
	text.Size = UDim2.new(1, -28, 0, 52)
	text.Parent = box

	local hint = label(box, "Press E to hear more, or tap to close", 11, Theme.Colors.Muted, Theme.Font.Regular)
	hint.Position = UDim2.new(0, 14, 1, -22)
	hint.Size = UDim2.new(1, -28, 0, 16)

	local token = 0
	local function hideDialogue()
		token += 1
		box.Visible = false
	end

	dialogueRemote.OnClientEvent:Connect(function(d)
		if type(d) ~= "table" or type(d.Text) ~= "string" then
			return
		end
		token += 1
		local mine = token
		npcName.Text = tostring(d.Name or "")
		counter.Text = `{d.Index or 1}/{d.Total or 1}`
		text.Text = d.Text
		box.Visible = true
		task.delay(9, function()
			if token == mine then
				box.Visible = false
			end
		end)
	end)
	box.Activated:Connect(hideDialogue)

	-- ---------- Panel wiring ----------
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
			render()
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	render()
	requestRemote:FireServer()
end

return WorldUI
'@
Replace-IfOld 'src/client/WorldUI.luau' $worldUi 'local ROW_HEIGHT = 50' 'Area banner: "Entering'

# =====================================================================
# 5) Version + docs
# =====================================================================
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = 'Version = "0.46.0"'; New = 'Version = "0.47.0"'; Done = 'Version = "0.47.0"' }
)

$designDoc = @'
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
'@
Write-ProjectFile 'docs/WORLD_DESIGN.md' $designDoc

$docRow = @'
| 41 | change11.ps1 | World Architecture v1 (Module 49): Regions registry, Pet Meadow + Forge Hill (second row, Southern Frontier), fast travel after first visit, area banner, region Map. Plan: docs/WORLD_DESIGN.md |
| 42 | - | Ideas: NPC services, zone economy, world events (see WORLD_DESIGN.md), seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap row'
       Old = '| 41 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |'
       New = $docRow.TrimEnd()
       Done = 'World Architecture v1 (Module 49)' }
)

Write-Host ""
Ok "change11 (World Architecture v1) tayyar. Rojo chalao: rojo serve, phir Studio me Connect."
Info "Test: Map me Hub + 2 region. South ja kar Pet Meadow / Forge Hill. Pet Shop, Fusion Pen, Gear Store, Skill Academy par E dabao."