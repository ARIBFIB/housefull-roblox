<#
 upload-audio.ps1 - assets\music\<Zone>.mp3 aur assets\ambience\<Name>.mp3 ko Roblox par upload karke ID src\shared\Assets.luau me likhta hai.
 Chalane se pehle (ek baar): Creator Hub > Open Cloud > API Keys me key banao (Assets: Read + Write), phir PowerShell me:
   $env:ROBLOX_API_KEY = "aapki-key"
   .\tools\upload-audio.ps1 -UserId 123456789        (group ho to -GroupId 123456)
 File ke naam Assets.luau ke key se milne chahiye, jaise Park.mp3, Beach.ogg, Rain.mp3, Night.mp3, Default.mp3.
 Sirf aisi audio upload karo jiska haq aapke paas ho (apni banayi / licensed / CC0). Jo key pehle se ID rakhti hai use chhod deta hai (-Force = dobara upload).
#>
param(
    [string]$UserId = $env:ROBLOX_USER_ID,
    [string]$GroupId = $env:ROBLOX_GROUP_ID,
    [string]$ApiKey = $env:ROBLOX_API_KEY,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path $PSScriptRoot -Parent
if (-not $Root) { $Root = (Get-Location).Path }
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
Add-Type -AssemblyName System.Net.Http

if (-not $ApiKey) { Write-Host "ROBLOX_API_KEY set nahi hai." -ForegroundColor Red; exit 1 }
if (-not $UserId -and -not $GroupId) { Write-Host "-UserId ya -GroupId do." -ForegroundColor Red; exit 1 }

$assetsFile = Join-Path $Root 'src\shared\Assets.luau'
$text = [System.IO.File]::ReadAllText($assetsFile).Replace("`r`n", "`n")

function Get-Section([string]$name) {
    $m = [regex]::Match($text, "(?s)Assets\.$name = \{.*?\n\}")
    return $m
}

function Test-HasId([string]$section, [string]$key) {
    $m = Get-Section $section
    if (-not $m.Success) { return $null }
    $k = [regex]::Match($m.Value, "(?m)^\t$key = \{ Id = `"([^`"]*)`"")
    if (-not $k.Success) { return $null }
    return ($k.Groups[1].Value -ne '')
}

function Set-AssetId([string]$section, [string]$key, [string]$id) {
    $m = Get-Section $section
    $new = [regex]::Replace($m.Value, "(?m)^(\t$key = \{ Id = `")[^`"]*(`")", "`${1}$id`${2}")
    $script:text = $text.Substring(0, $m.Index) + $new + $text.Substring($m.Index + $m.Length)
}

function Send-Audio([string]$path, [string]$name) {
    $ext = [System.IO.Path]::GetExtension($path).ToLower()
    $mime = switch ($ext) { '.mp3' { 'audio/mpeg' } '.ogg' { 'audio/ogg' } '.wav' { 'audio/wav' } default { throw "Format $ext nahi chalta (mp3/ogg/wav)" } }
    $creator = if ($GroupId) { @{ groupId = "$GroupId" } } else { @{ userId = "$UserId" } }
    $meta = @{ assetType = 'Audio'; displayName = "Housefull $name"; description = 'Housefull game audio'; creationContext = @{ creator = $creator } } | ConvertTo-Json -Depth 6 -Compress

    $client = New-Object System.Net.Http.HttpClient
    $client.DefaultRequestHeaders.Add('x-api-key', $ApiKey)
    $form = New-Object System.Net.Http.MultipartFormDataContent
    $form.Add((New-Object System.Net.Http.StringContent($meta, [System.Text.Encoding]::UTF8, 'application/json')), 'request')
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $file = New-Object System.Net.Http.ByteArrayContent(,$bytes)
    $file.Headers.ContentType = New-Object System.Net.Http.Headers.MediaTypeHeaderValue($mime)
    $form.Add($file, 'fileContent', [System.IO.Path]::GetFileName($path))

    $resp = $client.PostAsync('https://apis.roblox.com/assets/v1/assets', $form).Result
    $body = $resp.Content.ReadAsStringAsync().Result
    if (-not $resp.IsSuccessStatusCode) { throw "Upload fail ($($resp.StatusCode)): $body" }
    $op = $body | ConvertFrom-Json
    $opPath = $op.path
    for ($i = 0; $i -lt 40; $i++) {
        if ($op.done) { break }
        Start-Sleep -Seconds 3
        $op = Invoke-RestMethod -Uri "https://apis.roblox.com/assets/v1/$opPath" -Headers @{ 'x-api-key' = $ApiKey }
    }
    if (-not $op.done) { throw "Moderation abhi chal rahi hai, thodi der baad dobara chalao ($opPath)" }
    if ($op.error) { throw "Roblox ne reject kiya: $($op.error.message)" }
    return $op.response.assetId
}

$jobs = @(
    @{ Dir = 'assets\music'; Section = 'Music' },
    @{ Dir = 'assets\ambience'; Section = 'Ambience' }
)
$done = 0
foreach ($job in $jobs) {
    $dir = Join-Path $Root $job.Dir
    if (-not (Test-Path $dir)) { continue }
    foreach ($f in Get-ChildItem $dir -File | Where-Object { $_.Extension -match '^\.(mp3|ogg|wav)$' }) {
        $key = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        $has = Test-HasId $job.Section $key
        if ($null -eq $has) { Write-Host "[WARN] $($job.Section).$key Assets.luau me nahi hai, $($f.Name) chhoda" -ForegroundColor Yellow; continue }
        if ($has -and -not $Force) { Write-Host "[INFO] $($job.Section).$key me ID pehle se hai, chhoda (-Force se dobara)" -ForegroundColor Cyan; continue }
        Write-Host "[INFO] Upload: $($f.Name)" -ForegroundColor Cyan
        try {
            $id = Send-Audio $f.FullName $key
            Set-AssetId $job.Section $key "$id"
            [System.IO.File]::WriteAllText($assetsFile, $text, $Utf8NoBom)
            Write-Host "[ OK ] $($job.Section).$key = $id" -ForegroundColor Green
            $done++
        } catch {
            Write-Host "[FAIL] $($f.Name): $($_.Exception.Message)" -ForegroundColor Red
        }
    }
}
Write-Host "Khatam: $done audio upload hui. Studio me Rojo se sync karo." -ForegroundColor Green
