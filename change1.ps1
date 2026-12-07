<#
 change36.ps1 - Housefull : Menu declutter (progressive unlocks)
 Project folder se run karo (change35 ke baad):
   .\change36.ps1

 Masla: change31-35 ke naye buttons (Spin, Decor, Titles, Fusion) pehle din se sab dikhte the. Menu bar me 17 button ho gaye
        (phone par 3-4 qatar), jabke game me change27 ka "ek ek feature kholte jao" system pehle se hai.
 Hal  : in 4 ko Unlocks.List me daal diya (UnlockService + UnlockUI generic hain, aur kuch badalna nahi pada):
          Daily Spin  3 min     House Decor  7 min     Titles  9 min     Pet Fusion  20 min + house level 2
        Order playtime ke hisaab se hai, "Next unlock" hint khud kaam karta hai. Purane players (jinke paas progress hai) ko sab kuch pehle se mil jata hai.
 Testing: src/shared/Unlocks.luau me UnlockAll = true karo to sab khula rehta hai.
 Note : ye UI-level gating hai (jaise baaki unlocks); server rules (spin, fusion, decor ke kharch) pehle ki tarah har haal me check hote hain.
#>

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

foreach ($need in 'src/shared/Config.luau','src/shared/Unlocks.luau') {
    if (-not (Test-Path (Join-Path $Root $need))) {
        Warn "$need nahi mila. Script Housefull project folder se chalao (change35 ke baad)."
        return
    }
}

function Normalize([string]$s) { return $s.Replace("`r`n", "`n") }

function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [System.IO.File]::WriteAllText($full, (Normalize $Content).TrimStart("`r","`n"), $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

# Ek file me kai (old -> new) badlaav. Har badlaav ke liye:
#   - agar $Done (nishani) pehle se file me hai -> skip (idempotent)
#   - agar old ek hi baar nahi mila -> WARN (file badal chuki hogi)
# $Edits = array of @{ Old=...; New=...; Done=... }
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

# Pehle check: change35 chal chuka hai?
$mb = [System.IO.File]::ReadAllText((Join-Path $Root 'src/client/MenuBar.luau'))
if (-not $mb.Contains('HousefullFusion')) {
    Warn "change35 pehle chalao (Fusion menu item nahi mila). Ab ruk raha hoon."
    return
}

Info "Step 1/3: Unlocks.luau - Spin, Decor, Titles, Fusion ko progressive unlock list me daalo"
$o1 = @'
{ Id = "Achievements", Name = "Trophies"
'@
$n1 = @'
{ Id = "Spin", Name = "Daily Spin", Desc = "One free spin every day.", Gui = "HousefullSpin", Minutes = 3, House = 1 },
	{ Id = "Achievements", Name = "Trophies"
'@
$o2 = @'
{ Id = "Social", Name = "Visit and Like"
'@
$n2 = @'
{ Id = "Decor", Name = "House Decor", Desc = "Paint your walls and floors.", Gui = "HousefullDecor", Minutes = 7, House = 1 },
	{ Id = "Social", Name = "Visit and Like"
'@
$o3 = @'
{ Id = "Bank", Name = "Bank"
'@
$n3 = @'
{ Id = "Titles", Name = "Titles", Desc = "Earn badges and show them over your head.", Gui = "HousefullTitles", Minutes = 9, House = 1 },
	{ Id = "Bank", Name = "Bank"
'@
$o4 = @'
{ Id = "ZonePark"
'@
$n4 = @'
{ Id = "Fusion", Name = "Pet Fusion", Desc = "Fuse spare pets into rarer ones.", Gui = "HousefullFusion", Minutes = 20, House = 2 },
	{ Id = "ZonePark"
'@
Patch-ProjectFile 'src/shared/Unlocks.luau' @(
    @{ Label = 'Spin'; Old = $o1; New = $n1; Done = 'Id = "Spin"' },
    @{ Label = 'Decor'; Old = $o2; New = $n2; Done = 'Id = "Decor"' },
    @{ Label = 'Titles'; Old = $o3; New = $n3; Done = 'Id = "Titles"' },
    @{ Label = 'Fusion'; Old = $o4; New = $n4; Done = 'Id = "Fusion"' }
)

Info "Step 2/3: Config version"
$o5 = @'
Version = "0.35.0"
'@
$n5 = @'
Version = "0.36.0"
'@
Patch-ProjectFile 'src/shared/Config.luau' @(
    @{ Label = 'version'; Old = $o5; New = $n5; Done = 'Version = "0.36.0"' }
)

Info "Step 3/3: roadmap"
$o6 = @'
| 30 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
$n6 = @'
| 30 | change36.ps1 | Menu declutter: Spin, Decor, Titles, Fusion join the progressive Unlock list |
| 31 | - | Ideas: seasonal pass (needs your Robux product IDs), gifting (safety review first) |
'@
Patch-ProjectFile 'docs/GAME_DESIGN.md' @(
    @{ Label = 'roadmap'; Old = $o6; New = $n6; Done = '| 30 | change36.ps1 |' }
)

Write-Host ""
Ok "change36 complete. Naye player ko ab pehle Shop/Store/House dikhega, baqi features minutes ke saath khulte jayenge."