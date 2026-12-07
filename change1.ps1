<#
 change14.ps1 - Housefull : World fix (Module 52) - change11 ki ghalti theek karta hai
 Project folder se run karo (change13 = World Region 2 ke baad):
   .\change14.ps1            (dobara chalane par kuch nahi badalta)
   .\change14.ps1 -Force     (sirf NAYE files dobara likhne ke liye)

 Kya hua tha: meri change11 ne GitHub ki purani copy dekh kar Pet Meadow + Forge Hill banaye the, jabki aap ke paas change13 se Beach Cove,
 Snow Peak, Neon District pehle se the (wahi jagah, wahi kaam). Isse zones ek doosre par chadh gaye, Map me naye 3 zones gayab ho gaye,
 aur Lucky Wheel / Mission Center / Decor Studio / Titles Hall ke buttons panel nahi khol rahe the.

 Ye script:
   1. Pet Meadow + Forge Hill hatata hai (zones, 8 stars, Pip + Brak NPC, unlock entries). Save data me inka kuch nahi bachta (khud saaf ho jata hai).
   2. Regions.luau: "Southern Frontier" ab Beach Cove / Snow Peak / Neon District. Jo zone region me na likha ho wo Map me "More Areas" me aata hai.
   3. WorldExpansion.luau: sirf area banner ka kaam + builder hook (purane Meadow/Forge builders hat gaye).
   4. WorldUI.luau: building panels wapas (Spin, Missions, Decor, Titles), aur ek kharab (mojibake) character theek.
   5. Config 0.50.0, docs (GAME_DESIGN roadmap, WORLD_DESIGN.md naya).
 Rakhta hai: area banner, fast travel after first visit, region wala Map (change11 ke achhe hisse).

 Zaroori: koi _backup folder nahi banta. Script me sirf ASCII hai (Windows PowerShell 5 me kharab character nahi aayega).
 Testing: Map kholo: Hub + Town Outskirts (3) + Southern Frontier (3: Beach / Snow / Neon). Beach me Lucky Wheel, Neon District me Mission Center /
 Decor Studio / Titles Hall par E dabao: panel khule. Pet Meadow / Forge Hill kahin nahi dikhne chahiye.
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

# Regex se hataata hai (CRLF / LF dono chalta hai). Match na mile to kuch nahi (idempotent).
function Strip-Regex([string]$RelPath, [string]$Pattern, [string]$Label) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = [System.IO.File]::ReadAllText($full)
    $new = [regex]::Replace($text, $Pattern, '')
    if ($new -ceq $text) { Info "Already clean: $RelPath ($Label)"; return }
    [System.IO.File]::WriteAllText($full, $new, $Utf8NoBom)
    Ok "Removed ($Label): $RelPath"
}

# Plain text badalta hai. Na mile to kuch nahi.
function Replace-Text([string]$RelPath, [string]$From, [string]$To, [string]$Label) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skip)"; return }
    $text = [System.IO.File]::ReadAllText($full)
    if (-not $text.Contains($From)) { Info "Already clean: $RelPath ($Label)"; return }
    [System.IO.File]::WriteAllText($full, $text.Replace($From, $To), $Utf8NoBom)
    Ok "Fixed ($Label): $RelPath"
}

# ---- Pehle check ----
foreach ($need in 'src/shared/Config.luau','src/shared/World.luau','src/shared/Unlocks.luau','src/server/Services/WorldService.luau','src/client/WorldUI.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Ye script Housefull project folder se chalao. Ab ruk raha hoon."
        return
    }
}
$worldText = [System.IO.File]::ReadAllText((Join-Path $Root 'src/shared/World.luau'))
if (-not $worldText.Contains('Id = "Beach"')) {
    Warn "World.luau me Beach Cove nahi mila (change13 nahi laga). Pehle change13 chalao. Ab ruk raha hoon."
    return
}

# =====================================================================
# 1) Pet Meadow + Forge Hill hatao
# =====================================================================
Strip-Regex 'src/shared/World.luau' '\r?\n\t-- change11: dusri qatar[^\r\n]*' 'zone comment'
Strip-Regex 'src/shared/World.luau' '\r?\n\t\{ Id = "(Meadow|Forge)", Name[^\r\n]*\r?\n\t\tGround[^\r\n]*' 'zones'
Strip-Regex 'src/shared/World.luau' '\r?\n\t\{ Id = "[DF][1-4]", Zone = "(Meadow|Forge)"[^\r\n]*' 'stars'
Strip-Regex 'src/shared/World.luau' '(?s)\r?\n\t\{\r?\n\t\tId = "(Pip|Brak)".*?\r?\n\t\},' 'npcs'
Strip-Regex 'src/shared/Unlocks.luau' '\r?\n\t\{ Id = "Zone(Meadow|Forge)"[^\r\n]*' 'unlocks'

# =====================================================================
# 2) Regions + WorldExpansion (naye, saaf)
# =====================================================================
$regions = @'
--!nonstrict
-- Regions (change11, change14 me theek kiya): world ka nakshaa. Shared; SERVER aur client dono padhte hain.
-- Naya zone jodna: World.luau (addZone + stars + npc + Props), Unlocks.luau (unlock), phir yahan Region + Info.
-- Jo zone yahan likha nahi hota wo Map me khud "More Areas" me aa jata hai (kuch gum nahi hota).

local World = require(script.Parent.World)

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
		Blurb = "Pets, gear and missions for bigger goals.",
		Accent = Color3.fromRGB(120, 200, 255),
		Tier = 2,
		Zones = { "Beach", "Snow", "Tech" },
	},
}

-- Kind = zone ka kaam. Highlights = Map me dikhne wali cheezein.
Regions.Info = {
	Market = { Kind = "Trade", Accent = Color3.fromRGB(255, 190, 80), Highlights = { "Bank", "Upgrade Stall", "Clock Tower" } },
	Park = { Kind = "Relax", Accent = Color3.fromRGB(120, 210, 130), Highlights = { "Fountain Plaza", "Pond", "Hidden stars" } },
	Workshop = { Kind = "Production", Accent = Color3.fromRGB(240, 150, 70), Highlights = { "Facility Hall", "Giant Gear", "Warehouses" } },
	Beach = { Kind = "Coast", Accent = Color3.fromRGB(90, 200, 230), Highlights = { "Pet Fusion Hut", "Lucky Wheel", "Lighthouse" } },
	Snow = { Kind = "Gear", Accent = Color3.fromRGB(170, 215, 255), Highlights = { "Gear Lodge", "Skill Cabin", "Ice rink" } },
	Tech = { Kind = "Missions", Accent = Color3.fromRGB(200, 120, 255), Highlights = { "Mission Center", "Decor Studio", "Titles Hall" } },
}

-- Jo zone kisi region me nahi likha, use "More Areas" me daal do
do
	local listed = {}
	for _, region in Regions.List do
		for _, zoneId in region.Zones do
			listed[zoneId] = true
		end
	end
	local others = {}
	for _, zone in World.Zones do
		if not listed[zone.Id] then
			table.insert(others, zone.Id)
		end
	end
	if #others > 0 then
		table.insert(Regions.List, {
			Id = "Other",
			Name = "More Areas",
			Blurb = "New places that are not in a region yet.",
			Accent = Color3.fromRGB(190, 195, 210),
			Tier = 99,
			Zones = others,
		})
	end
end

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
Replace-IfOld 'src/shared/Regions.luau' $regions '"Meadow", "Forge"' 'More Areas'

$expansion = @'
--!nonstrict
-- WorldExpansion (change11, change14 me saaf): zone builders ka hook + area tracking.
-- Naye zones ab data se bante hain (World.Props, change13). Agar kisi zone ko khaas code chahiye:
--   WorldExpansion.Builders[zoneId] = function(model, zone, kit) ... end
-- kit = { make, box, vcyl, billboard, addPrompt, openPanelFor, tree, stall, GY } (WorldService deta hai).
-- Attributes: Area = naam, AreaZone = zone Id ("" agar zone me nahi). Client (WorldUI) banner dikhata hai.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)

local WorldExpansion = {}
WorldExpansion.Builders = {}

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
Replace-IfOld 'src/server/Services/WorldExpansion.luau' $expansion 'Builders.Meadow' 'change14 me saaf'

# =====================================================================
# 3) WorldUI: panels wapas + kharab character
# =====================================================================
Patch-ProjectFile 'src/client/WorldUI.luau' @(
    @{ Label = 'building panels'
       Old = @'
	Skills = { gui = "HousefullSkills", panel = "SkillPanel" },
}
'@
       New = @'
	Skills = { gui = "HousefullSkills", panel = "SkillPanel" },
	Spin = { gui = "HousefullSpin", panel = "SpinPanel" },
	Missions = { gui = "HousefullMissions", panel = "MissionPanel" },
	Decor = { gui = "HousefullDecor", panel = "DecorPanel" },
	Titles = { gui = "HousefullTitles", panel = "TitlesPanel" },
}
'@
       Done = 'Missions = { gui = "HousefullMissions"' }
)
$moji = [string][char]0x00C2 + [string][char]0x00B7
Replace-Text 'src/client/WorldUI.luau' $moji '-' 'kharab character'

# =====================================================================
# 4) Version + docs
# =====================================================================
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = 'Version = "0.49.0"'; New = 'Version = "0.50.0"'; Done = 'Version = "0.50.0"' }
)

$designDoc = @'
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
'@
Replace-IfOld 'docs/WORLD_DESIGN.md' $designDoc 'Pet Meadow' 'Region 2: Southern Frontier'

$docRow = @'
| 44 | change14.ps1 | World fix (Module 52): Meadow/Forge hataye (change13 ke Beach/Snow/Neon se takra rahe the), Regions v2 (Southern Frontier = Beach/Snow/Neon, "More Areas" fallback), area banner, fast travel after first visit, region Map, building panels restored |
| 45 | - | Ideas: NPC services, zone economy, world events (see WORLD_DESIGN.md), seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap row'
       Old = '| 44 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |'
       New = $docRow.TrimEnd()
       Done = 'World fix (Module 52)' }
)

Write-Host ""
Ok "change14 (World fix) tayyar. Rojo chalao: rojo serve, phir Studio me Connect."
Info "Test: Map me Town Outskirts + Southern Frontier (Beach / Snow / Neon). Lucky Wheel, Mission Center, Decor Studio, Titles Hall par E dabao."