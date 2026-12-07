<#
 change4.ps1 - Housefull : World Module R6 (NPC daily gift). change3 ke baad chalao: .\change4.ps1 (dobara chalane par kuch nahi badalta)
 Har NPC se roz pehli baat par Tier x 25 coins. Sirf ASCII, koi _backup nahi.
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

if (-not (Test-Path (Join-Path $Root 'src/server/Services/WorldActivities.luau'))) { Warn "Pehle change1 chalao. Ab ruk raha hoon."; return }
$e = @()
$o = @'
for _, key in { "Secrets", "Regions" } do
'@
$n = @'
for _, key in { "Secrets", "Regions", "Gifts" } do
'@
$e += @{ Label = 'ensure Gifts'; Done = '"Regions", "Gifts"'; Old = $o; New = $n }
$o = @'
function WorldActivities.OnTalk(player: Player, npc, w): string?
	ensure(w)
'@
$n = @'
function WorldActivities.OnTalk(player: Player, npc, w): string?
	ensure(w)
	-- Daily gift (change4): har NPC se roz pehli baat par chhota tohfa, region Tier x 25 coins
	local today = dayNumber()
	if w.Gifts[npc.Id] ~= today then
		w.Gifts[npc.Id] = today
		local region = Regions.ByZone[npc.Zone]
		local gift = 25 * (region and region.Tier or 1)
		local got = api.DataService.AddCoins(player, gift)
		api.Notify(player, `{npc.Name} gave you a daily gift: +{got} coins`)
		api.Save(player)
	end
'@
$e += @{ Label = 'OnTalk gift'; Done = 'Daily gift'; Old = $o; New = $n }
Patch-ProjectFile 'src/server/Services/WorldActivities.luau' $e
$e = @()
$o = @'
## 3. Aage ke modules (proposal)
'@
$n = @'
## 2e. Module R6 (change4): NPC daily gift
Har NPC se roz (UTC) pehli baat par tohfa: region Tier x 25 coins. 8 NPC = roz ghoomne ki wajah.

## 3. Aage ke modules (proposal)
'@
$e += @{ Label = 'doc'; Done = 'Module R6 (change4)'; Old = $o; New = $n }
Patch-ProjectFile 'docs/WORLD_DESIGN.md' $e
$e = @()
$o = @'
| 48 | - | Ideas:
'@
$n = @'
| 48 | change4.ps1 | World Module R6: NPC daily gift (Tier x 25 coins) |
| 49 | - | Ideas:
'@
$e += @{ Label = 'gd'; Done = 'World Module R6'; Old = $o; New = $n }
Patch-ProjectFile 'docs/GAME_DESIGN.md' $e

Ok "change4 poora."