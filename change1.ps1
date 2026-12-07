<#
 change60.ps1 (file ka naam change1.ps1 hi rakho) - Housefull : STEP 2 = baaki 4 zones me nature + detail props (change59 ke baad chalao).
 Chalane ka tareeka (Housefull folder me):   .\change1.ps1
 Dobara chalana safe hai. Koi token / key nahi chahiye, koi asset ID nahi.

 Is change me:
  1. Workshop : 4 patthar (scrap), 4 jhaadi, 2 street lamp
  2. Beach    : 3 patthar, 4 jhaadi, 7 phool
  3. Snow     : 4 patthar, 4 barf-jhaadi, 2 thandi lamp
  4. Tech     : 3 dhaatu patthar, 4 jhaadi, 6 neon phool
  5. Config.Version 0.59.0 -> 0.60.0
 Naye prop type nahi, change59 ke bush / rock / flower / lamp hi use hote hain. Pehle se bani cheezein / stars / NPC se door rakhe gaye hain.
#>

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$Results = New-Object System.Collections.ArrayList

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }
function Normalize([string]$s) { return $s.Replace("`r`n", "`n") }
function Add-Result([string]$Step, [string]$Status, [string]$Note) {
    [void]$Results.Add([pscustomobject]@{ Step = $Step; Status = $Status; Note = $Note })
}

function Patch-Step([string]$Step, [string]$RelPath, [string]$Old, [string]$New, [string]$Done) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) {
        Warn "Missing: $RelPath"
        Add-Result $Step 'REH GAYA' "file nahi mili: $RelPath"
        return
    }
    $text = Normalize ([System.IO.File]::ReadAllText($full))
    $oldN = Normalize $Old
    $newN = Normalize $New
    if ($text.Contains((Normalize $Done))) {
        Info "Already up to date: $RelPath"
        Add-Result $Step 'PEHLE SE THA' $RelPath
        return
    }
    $first = $text.IndexOf($oldN)
    if ($first -lt 0) {
        Warn "[$RelPath] anchor nahi mila."
        Add-Result $Step 'REH GAYA' "anchor nahi mila: $RelPath"
        return
    }
    if ($text.IndexOf($oldN, $first + 1) -ge 0) {
        Warn "[$RelPath] anchor kai baar mila, kuch nahi badla."
        Add-Result $Step 'REH GAYA' "anchor kai baar mila: $RelPath"
        return
    }
    $text = $text.Substring(0, $first) + $newN + $text.Substring($first + $oldN.Length)
    [System.IO.File]::WriteAllText($full, $text, $Utf8NoBom)
    Ok "Patched: $RelPath"
    Add-Result $Step 'HOGAYA' $RelPath
}

Info "change60: Step 2 - baaki zones ke props"

$worldPath = Join-Path $Root 'src\shared\World.luau'
if (-not (Test-Path $worldPath)) { Warn "src\shared\World.luau nahi mili. Housefull folder me chalao."; exit 1 }
if (-not (Normalize ([System.IO.File]::ReadAllText($worldPath))).Contains('-- change59: nature props')) {
    Warn "change59 (Step 1) pehle nahi chala. Pehle wo chalao."
    exit 1
}

$wd_old = @'
Z = 197.5, Color = RED },
})

return World
'@

$wd_new = @'
Z = 197.5, Color = RED },
})

-- change60: baaki zones ke nature + detail props. Positions pehle se bani imaratein / stars / NPC se door check ki hain.
local LAMP_WARM, LAMP_ICE = D(255, 220, 120), D(160, 210, 255)
local SCRAP, ICEROCK, METAL = D(110, 108, 112), D(150, 160, 180), D(70, 75, 95)
local SNOWBUSH, TECHBUSH = D(190, 215, 200), D(40, 110, 90)
local NEON_C, NEON_P = D(60, 230, 255), D(255, 70, 190)

addProps("Workshop", {
	{ T = "rock", X = 90, Z = 200, Rot = 30, Color = SCRAP }, { T = "rock", X = 170, Z = 215, Rot = 100, S = 1.2, Color = SCRAP },
	{ T = "rock", X = 120, Z = 150, Rot = 60, S = 0.9, Color = SCRAP }, { T = "rock", X = 142, Z = 150, Rot = 150, Color = SCRAP },
	{ T = "bush", X = 88, Z = 170 }, { T = "bush", X = 172, Z = 170 }, { T = "bush", X = 95, Z = 232 }, { T = "bush", X = 165, Z = 236, S = 1.1 },
	{ T = "lamp", X = 105, Z = 200, Color = LAMP_WARM }, { T = "lamp", X = 155, Z = 200, Color = LAMP_WARM },
})

addProps("Beach", {
	{ T = "rock", X = -165, Z = 340, Rot = 40, S = 1.2, Color = D(170, 160, 140) }, { T = "rock", X = -112, Z = 345, Rot = 110, Color = D(170, 160, 140) },
	{ T = "rock", X = -88, Z = 366, Rot = 10, S = 0.9, Color = D(170, 160, 140) },
	{ T = "bush", X = -176, Z = 312 }, { T = "bush", X = -84, Z = 300 }, { T = "bush", X = -84, Z = 340 }, { T = "bush", X = -118, Z = 298 },
	{ T = "flower", X = -150, Z = 330, Color = PINK }, { T = "flower", X = -148.5, Z = 331.5, Color = YELLOW }, { T = "flower", X = -151.5, Z = 331.5, Color = WHITE },
	{ T = "flower", X = -110, Z = 332, Color = RED }, { T = "flower", X = -108.5, Z = 333.5, Color = YELLOW }, { T = "flower", X = -111.5, Z = 333.5, Color = PINK },
	{ T = "flower", X = -134, Z = 322, Color = WHITE },
})

addProps("Snow", {
	{ T = "rock", X = -24, Z = 350, Rot = 20, Color = ICEROCK }, { T = "rock", X = 24, Z = 336, Rot = 80, S = 1.2, Color = ICEROCK },
	{ T = "rock", X = -44, Z = 330, Rot = 130, S = 0.9, Color = ICEROCK }, { T = "rock", X = 30, Z = 368, Rot = 50, Color = ICEROCK },
	{ T = "bush", X = -8, Z = 314, Color = SNOWBUSH }, { T = "bush", X = 10, Z = 314, Color = SNOWBUSH },
	{ T = "bush", X = -44, Z = 360, Color = SNOWBUSH }, { T = "bush", X = 44, Z = 356, Color = SNOWBUSH, S = 1.1 },
	{ T = "lamp", X = -14, Z = 330, Color = LAMP_ICE }, { T = "lamp", X = 14, Z = 330, Color = LAMP_ICE },
})

addProps("Tech", {
	{ T = "rock", X = 120, Z = 300, Rot = 25, Color = METAL }, { T = "rock", X = 142, Z = 304, Rot = 95, S = 0.9, Color = METAL },
	{ T = "rock", X = 86, Z = 348, Rot = 160, S = 1.1, Color = METAL },
	{ T = "bush", X = 86, Z = 320, Color = TECHBUSH }, { T = "bush", X = 174, Z = 320, Color = TECHBUSH },
	{ T = "bush", X = 110, Z = 362, Color = TECHBUSH }, { T = "bush", X = 150, Z = 362, Color = TECHBUSH },
	{ T = "flower", X = 112, Z = 336, Color = NEON_C }, { T = "flower", X = 113.5, Z = 337.5, Color = NEON_P }, { T = "flower", X = 110.5, Z = 337.5, Color = NEON_C },
	{ T = "flower", X = 148, Z = 336, Color = NEON_P }, { T = "flower", X = 149.5, Z = 337.5, Color = NEON_C }, { T = "flower", X = 146.5, Z = 337.5, Color = NEON_P },
})

return World
'@

Patch-Step 'Kaam 1-4: Workshop / Beach / Snow / Tech props (World.luau)' 'src\shared\World.luau' $wd_old $wd_new '-- change60: baaki zones'
Patch-Step 'Kaam 5: Config.Version 0.60.0' 'src\shared\Config.luau' 'Version = "0.59.0",' 'Version = "0.60.0",' 'Version = "0.60.0"'

Write-Host ""
Write-Host "================ change60 natija ================" -ForegroundColor White
foreach ($r in $Results) {
    $color = 'Green'
    if ($r.Status -eq 'PEHLE SE THA') { $color = 'Cyan' }
    if ($r.Status -eq 'REH GAYA') { $color = 'Red' }
    Write-Host ("[{0,-13}] {1}  ({2})" -f $r.Status, $r.Step, $r.Note) -ForegroundColor $color
}
Write-Host ""
Write-Host "Ab kya REH GAYA:" -ForegroundColor White
Write-Host "  Step 3: Lighting: zone ke hisaab se halka mood (Beach warm, Snow thanda, Cave dark-glow)"
Write-Host "  Step 4: tools\find-assets.ps1 (Creator Store asset ID dhoondna, API key env se)"
Write-Host "  Step 5: Assets.Models me aapke chune hue safe IDs"
Write-Host ""
Write-Host "Test: rojo serve, Play. Workshop / Beach / Snow / Tech me patthar, jhaadi, phool, lamps dikhne chahiye." -ForegroundColor Cyan
if (($Results | Where-Object { $_.Status -eq 'REH GAYA' }).Count -gt 0) { exit 1 }