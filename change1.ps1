<#
 change4.ps1 - Housefull : Asli sounds (change1-3 ke baad chalao).
 Chalane ka tareeka:
   .\change4.ps1                              (download karta hai, phir API key / User ID puchta hai)
   .\change4.ps1 -ApiKey <key> -UserId <id>   (seedha upload bhi)
   .\change4.ps1 -SkipUpload                  (sirf download + Sfx patch, upload nahi)
 Dobara chalane par jo sound upload ho chuke wo dobara upload nahi hote (assets/sounds/ids.json).

 Ye script:
  1. Kenney "Interface Sounds" (CC0, free, commercial OK) GitHub se download karti hai -> assets/sounds
  2. Roblox Open Cloud API se aapke account par upload karti hai (roblox games me aapke apne upload hue sounds hi sab jagah chalte hain)
  3. shared/SoundIds.luau likhti hai (naam -> rbxassetid)
  4. client/Sfx.luau ko patch karti hai ki wo SoundIds use kare (jo sound na ho, purana click chalta rahe)
  - API key disk par save nahi hoti, screen par print nahi hoti. Sirf ASCII.
#>
param(
    [string]$ApiKey = $env:ROBLOX_API_KEY,
    [string]$UserId = $env:ROBLOX_USER_ID,
    [switch]$SkipUpload,
    [switch]$Force,
    [string]$ApiBase = 'https://apis.roblox.com',
    [string]$SoundBase = 'https://raw.githubusercontent.com/Calinou/kenney-interface-sounds/master/addons/kenney_interface_sounds'
)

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

if (-not (Test-Path (Join-Path $Root 'src/client/Sfx.luau')) -or -not (Test-Path (Join-Path $Root 'src/shared/Theme.luau'))) {
    Warn "Housefull project folder nahi mila (src/client/Sfx.luau missing). Script ko project ke root me rakh kar chalao. Ab ruk raha hoon."
    return
}
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

# Roblox ko Open Cloud API se upload karne ke liye ye 2 cheezein chahiye (script inhe disk par save nahi karta):
#   -ApiKey  : create.roblox.com/dashboard/credentials -> Create API Key -> Access Permissions: "Assets API" (Read + Write)
#   -UserId  : aapke profile URL ka number (roblox.com/users/NUMBER/profile)

# Sound naam (Sfx.luau wale) -> Kenney file. Pehle wale sabse zyada farak daalte hain (upload ki mahine ki limit khatam ho to baaki baad me).
# Mujhe sounds sunai nahi dete: chunav naam aur lambai se kiya hai. Pasand na aaye to yahan file ka naam badlo aur dobara chalao.
$Map = [ordered]@{
    Coin     = @{ File = 'glass_002';        Volume = 0.45 }
    Reward   = @{ File = 'confirmation_004'; Volume = 0.5 }
    LevelUp  = @{ File = 'select_006';       Volume = 0.55 }
    Purchase = @{ File = 'confirmation_002'; Volume = 0.5 }
    Unlock   = @{ File = 'maximize_005';     Volume = 0.5 }
    Click    = @{ File = 'click_001';        Volume = 0.4 }
    Claim    = @{ File = 'glass_001';        Volume = 0.5 }
    Confirm  = @{ File = 'confirmation_001'; Volume = 0.45 }
    Pop      = @{ File = 'pluck_001';        Volume = 0.35 }
    Open     = @{ File = 'open_002';         Volume = 0.3 }
    Close    = @{ File = 'close_002';        Volume = 0.3 }
    Error    = @{ File = 'error_003';        Volume = 0.4 }
    Fail     = @{ File = 'error_001';        Volume = 0.35 }
    Whoosh   = @{ File = 'maximize_007';     Volume = 0.3 }
    Thud     = @{ File = 'drop_001';         Volume = 0.45 }
    Toggle   = @{ File = 'toggle_001';       Volume = 0.35 }
    Tab      = @{ File = 'select_007';       Volume = 0.3 }
    Hover    = @{ File = 'tick_004';         Volume = 0.2 }
    Disabled = @{ File = 'error_008';        Volume = 0.3 }
}

$soundDir = Join-Path $Root 'assets/sounds'
if (-not (Test-Path $soundDir)) { New-Item -ItemType Directory -Path $soundDir -Force | Out-Null }

# ---------------------------------------------------------------------------------------------
# 1. Download: Kenney "Interface Sounds" (CC0 = free, commercial bhi chalta hai, credit zaroori nahi)
# ---------------------------------------------------------------------------------------------
Info "Sounds download ho rahe hain (Kenney Interface Sounds, CC0)..."
$downloaded = 0
foreach ($name in $Map.Keys) {
    $file = $Map[$name].File + '.wav'
    $dest = Join-Path $soundDir $file
    if ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 100)) { continue }
    try {
        Invoke-WebRequest -Uri "$SoundBase/$file" -OutFile $dest -UseBasicParsing
        $bytes = [System.IO.File]::ReadAllBytes($dest)
        if ($bytes.Length -lt 100 -or [System.Text.Encoding]::ASCII.GetString($bytes, 0, 4) -ne 'RIFF') {
            Remove-Item $dest -Force
            Warn "$file sahi WAV nahi nikla (hata diya)"
            continue
        }
        $downloaded++
    } catch {
        Warn "$file download nahi hua: $($_.Exception.Message)"
    }
}
Ok "Downloaded: $downloaded new file(s) in assets/sounds"
$credits = "Sounds: Kenney Interface Sounds 1.0 (www.kenney.nl), License CC0 1.0.`nSource: https://github.com/Calinou/kenney-interface-sounds`n"
[System.IO.File]::WriteAllText((Join-Path $soundDir 'CREDITS.txt'), $credits, $Utf8NoBom)

# ---------------------------------------------------------------------------------------------
# 2. Upload to Roblox (Open Cloud Assets API). Pehle upload hue files ids.json se wapas milte hain: dobara upload nahi hota.
# ---------------------------------------------------------------------------------------------
$idsPath = Join-Path $soundDir 'ids.json'
$ids = @{}
if (Test-Path $idsPath) {
    try {
        $obj = [System.IO.File]::ReadAllText($idsPath) | ConvertFrom-Json
        foreach ($p in $obj.PSObject.Properties) { $ids[$p.Name] = [string]$p.Value }
    } catch { Warn "ids.json padh nahi paya, naye sire se upload hoga" }
}

$pending = @()
foreach ($name in $Map.Keys) {
    $file = $Map[$name].File + '.wav'
    if (-not $ids.ContainsKey($file) -and (Test-Path (Join-Path $soundDir $file))) { $pending += $name }
}

function Save-Ids {
    $o = [ordered]@{}
    foreach ($k in ($ids.Keys | Sort-Object)) { $o[$k] = $ids[$k] }
    [System.IO.File]::WriteAllText($idsPath, ($o | ConvertTo-Json), $Utf8NoBom)
}

function Upload-Sound([string]$Path, [string]$DisplayName) {
    # returns @{ Id = '...' } ya @{ Error = '...'; Stop = $true/$false }
    $form = New-Object System.Net.Http.MultipartFormDataContent
    $req = @{ assetType = 'Audio'; displayName = $DisplayName; description = 'Housefull game sound (Kenney CC0)'; creationContext = @{ creator = @{ userId = "$UserId" } } } | ConvertTo-Json -Depth 5 -Compress
    $part = New-Object System.Net.Http.StringContent($req, [System.Text.Encoding]::UTF8)
    $part.Headers.ContentType = $null
    $part.Headers.ContentDisposition = New-Object System.Net.Http.Headers.ContentDispositionHeaderValue('form-data')
    $part.Headers.ContentDisposition.Name = '"request"'
    $form.Add($part)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $fc = New-Object System.Net.Http.ByteArrayContent(, $bytes)
    $fc.Headers.ContentType = [System.Net.Http.Headers.MediaTypeHeaderValue]::Parse('audio/wav')
    $fc.Headers.ContentDisposition = New-Object System.Net.Http.Headers.ContentDispositionHeaderValue('form-data')
    $fc.Headers.ContentDisposition.Name = '"fileContent"'
    $fc.Headers.ContentDisposition.FileName = '"' + [System.IO.Path]::GetFileName($Path) + '"'
    $form.Add($fc)
    try {
        $resp = $script:http.PostAsync("$ApiBase/assets/v1/assets", $form).Result
        $text = $resp.Content.ReadAsStringAsync().Result
    } catch {
        return @{ Error = "network: $($_.Exception.Message)"; Stop = $false }
    }
    $code = [int]$resp.StatusCode
    if (-not $resp.IsSuccessStatusCode) {
        $short = if ($text.Length -gt 220) { $text.Substring(0, 220) } else { $text }
        $stop = ($code -eq 401 -or $code -eq 403 -or $code -eq 429 -or $text -match '(?i)quota|limit')
        return @{ Error = "HTTP $code $short"; Stop = $stop }
    }
    $op = $text | ConvertFrom-Json
    if (-not $op.path) { return @{ Error = 'operation path nahi mila'; Stop = $false } }
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 700
        try {
            $r = $script:http.GetAsync("$ApiBase/assets/v1/$($op.path)").Result
            $o = $r.Content.ReadAsStringAsync().Result | ConvertFrom-Json
        } catch { continue }
        if ($o.done) {
            if ($o.error) { return @{ Error = "rejected: $($o.error.message)"; Stop = $false } }
            if ($o.response -and $o.response.assetId) { return @{ Id = [string]$o.response.assetId } }
            return @{ Error = 'assetId nahi mila'; Stop = $false }
        }
    }
    return @{ Error = 'timeout (Roblox ne abhi review pura nahi kiya). Thodi der baad dobara chalao'; Stop = $false }
}

if ($pending.Count -eq 0) {
    Info "Upload ke liye kuch baaki nahi (sab IDs ids.json me hain)"
} elseif ($SkipUpload) {
    Info "-SkipUpload: upload chhoda. $($pending.Count) sound baaki hain."
} else {
    if ([string]::IsNullOrWhiteSpace($ApiKey)) {
        Write-Host ""
        Info "$($pending.Count) sound Roblox par upload karne hain. API key paste karo (typing dikhegi nahi). Enter = abhi upload nahi."
        $sec = Read-Host "Roblox API key" -AsSecureString
        $ApiKey = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
    }
    if (-not [string]::IsNullOrWhiteSpace($ApiKey) -and [string]::IsNullOrWhiteSpace($UserId)) {
        $UserId = Read-Host "Roblox User ID (profile URL ka number)"
    }
    if ([string]::IsNullOrWhiteSpace($ApiKey) -or [string]::IsNullOrWhiteSpace($UserId)) {
        Warn "API key / User ID nahi mili: upload chhoda. Baad me dobara chalao."
    } else {
        Add-Type -AssemblyName System.Net.Http
        $script:http = New-Object System.Net.Http.HttpClient
        $script:http.Timeout = [TimeSpan]::FromSeconds(60)
        $script:http.DefaultRequestHeaders.Add('x-api-key', $ApiKey.Trim())
        $stopAll = $false
        foreach ($name in $pending) {
            if ($stopAll) { break }
            $file = $Map[$name].File + '.wav'
            Info "Uploading $name ($file) ..."
            $res = Upload-Sound (Join-Path $soundDir $file) "Housefull_$name"
            if ($res.Id) {
                $ids[$file] = $res.Id
                Save-Ids
                Ok "$name -> rbxassetid://$($res.Id)"
            } else {
                Warn "$name upload nahi hua: $($res.Error)"
                if ($res.Stop) {
                    Warn "Yahin ruk raha hoon (key / permission / mahine ki limit). Jo ho chuka wo save hai, baad me dobara chalane par baaki hoga."
                    $stopAll = $true
                }
            }
        }
        $script:http.Dispose()
    }
}

# ---------------------------------------------------------------------------------------------
# 3. shared/SoundIds.luau (generated: har run par naye sire se likha jata hai)
# ---------------------------------------------------------------------------------------------
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('--!nonstrict')
$lines.Add('-- SoundIds (change4): GENERATED by change4.ps1 (har run par badal sakta hai). Sfx.luau isse sounds uthata hai.')
$lines.Add('-- Naam = Sfx.Play ka naam. Entry na ho to purana click sound chalta hai. Is file me haath se mat badlo (har run par dobara likhi jati hai): ID badalna ho to assets/sounds/ids.json me badlo.')
$lines.Add('local SoundIds = {}')
$have = 0
foreach ($name in $Map.Keys) {
    $file = $Map[$name].File + '.wav'
    if ($ids.ContainsKey($file)) {
        $vol = $Map[$name].Volume.ToString([System.Globalization.CultureInfo]::InvariantCulture)
        $lines.Add("SoundIds.$name = { Id = `"rbxassetid://$($ids[$file])`", Pitch = 1, Volume = $vol }")
        $have++
    }
}
$lines.Add('return SoundIds')
[System.IO.File]::WriteAllText((Join-Path $Root 'src/shared/SoundIds.luau'), (($lines -join "`n") + "`n"), $Utf8NoBom)
Ok "Wrote: src/shared/SoundIds.luau ($have sound mapped)"

# ---------------------------------------------------------------------------------------------
# 4. client/Sfx.luau: SoundIds ko use kare (purane click sound fallback ke taur par rehte hain)
# ---------------------------------------------------------------------------------------------
$e = @()
$o = @'
local SoundService = game:GetService("SoundService")
'@
$n = @'
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

-- change4: asli sounds shared/SoundIds.luau se (khali ho to neeche wala click sound chalta hai)
local SoundIds = {}
do
	local shared = ReplicatedStorage:WaitForChild("Shared", 10)
	local module = shared and shared:WaitForChild("SoundIds", 10)
	if module then
		local ok, result = pcall(require, module)
		if ok and type(result) == "table" then
			SoundIds = result
		end
	end
end
'@
$e += @{ Label = 'SoundIds require'; Done = 'local SoundIds = {}'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
$o = @'
	sound.SoundId = def.id
'@
$n = @'
	local custom = SoundIds[name]
	sound.SoundId = if custom then custom.Id else def.id
'@
$e += @{ Label = 'SoundId'; Done = 'local custom = SoundIds[name]'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
$o = @'
	sound.Volume = def.volume * (
'@
$n = @'
	sound.Volume = ((custom and custom.Volume) or def.volume) * (
'@
$e += @{ Label = 'Volume'; Done = '(custom and custom.Volume)'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
$o = @'
	sound.PlaybackSpeed = def.pitch * (1 + (pitchBoost or 0))
'@
$n = @'
	sound.PlaybackSpeed = ((custom and custom.Pitch) or def.pitch) * (1 + (pitchBoost or 0))
'@
$e += @{ Label = 'Pitch'; Done = '(custom and custom.Pitch)'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
Patch-ProjectFile 'src/client/Sfx.luau' $e

# ---------------------------------------------------------------------------------------------
# 5. Version + docs
# ---------------------------------------------------------------------------------------------
Replace-Text 'src/shared/Config.luau' 'Version = "0.54.0"' 'Version = "0.55.0"' 'version bump'
$e = @()
$o = @'
| 52 | - | Ideas: NPC services
'@
$n = @'
| 52 | change4.ps1 | Real sounds: downloads Kenney CC0 interface sounds, uploads to Roblox (Open Cloud), Sfx uses shared/SoundIds.luau |
| 53 | - | Ideas: NPC services
'@
$e += @{ Label = 'game design row'; Done = 'Real sounds: downloads Kenney'; Old = $o.TrimEnd("`r","`n"); New = $n.TrimEnd("`r","`n") }
Patch-ProjectFile 'docs/GAME_DESIGN.md' $e

Write-Host ""
if ($have -gt 0) {
    Ok "change4 complete: $have sound(s) ready. Rojo sync karke Play dabao."
} else {
    Ok "change4 complete: sounds download ho gaye, par abhi Roblox par upload nahi hue (game purane click sound par hi chalega)."
    Info "Upload ke liye dobara chalao:  .\change4.ps1 -ApiKey <key> -UserId <number>"
}
Info "Upload ke baad Roblox audio ko review karta hai: kabhi koi sound reject ho sakta hai (Output me 'rejected' dikhega)."