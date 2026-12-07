<#
 change1.ps1 - Housefull : LOCAL RUN / TEST helper (rojo build + Studio open + rojo serve)
 Chalane ka tareeka (Housefull folder me):   .\change1.ps1
 Dobara chalana safe hai. Game code ko nahi badalta, sirf build/serve karta hai.

 Ye script:
  1. Rojo dhoondta hai (PATH / Rokit / tools\bin). Na mile to GitHub se tools\bin me utaar leta hai
  2. Housefull.rbxl dobara build karta hai
  3. Roblox Studio me Housefull.rbxl kholta hai
  4. rojo serve chalata hai (localhost:34872)  -> Studio me Rojo plugin se Connect dabao
  5. Studio me F5 (Play) dabao, game test karo

 Band karne ke liye: Ctrl+C
#>

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

if (-not (Test-Path (Join-Path $Root 'default.project.json'))) {
    Warn "default.project.json nahi mili. Housefull folder me chalao."
    exit 1
}

# ---------- 1. Rojo dhoondo ----------
$RojoVersion = '7.7.1'
$BinDir = Join-Path $Root 'tools\bin'
$rojo = $null

$cmd = Get-Command rojo -ErrorAction SilentlyContinue
if ($cmd) { $rojo = $cmd.Source }

if (-not $rojo) {
    $cands = @(
        (Join-Path $env:USERPROFILE '.rokit\bin\rojo.exe'),
        (Join-Path $BinDir 'rojo.exe')
    )
    foreach ($c in $cands) { if (Test-Path $c) { $rojo = $c; break } }
}

if (-not $rojo) {
    Info "Rojo nahi mila. v$RojoVersion GitHub se utaar raha hoon..."
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
        $zip = Join-Path $env:TEMP "rojo-$RojoVersion.zip"
        $url = "https://github.com/rojo-rbx/rojo/releases/download/v$RojoVersion/rojo-$RojoVersion-windows-x86_64.zip"
        Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
        Expand-Archive -Path $zip -DestinationPath $BinDir -Force
        Remove-Item $zip -Force -ErrorAction SilentlyContinue
        $rojo = Join-Path $BinDir 'rojo.exe'
    } catch {
        Warn "Rojo download fail: $($_.Exception.Message)"
        Warn "Manual: https://github.com/rojo-rbx/rojo/releases se rojo.exe tools\bin me rakh do, phir dobara chalao."
        exit 1
    }
}
if (-not (Test-Path $rojo)) { Warn "rojo.exe nahi mila."; exit 1 }
Ok "Rojo: $rojo"
& $rojo --version

# .gitignore me tools\bin (agar git use ho)
$gi = Join-Path $Root '.gitignore'
if (Test-Path $gi) {
    $giText = [System.IO.File]::ReadAllText($gi)
    if ($giText -notmatch '(?m)^tools/bin/?\s*$') {
        [System.IO.File]::AppendAllText($gi, "`r`ntools/bin/`r`n")
    }
}

# ---------- 2. Build ----------
Info "Housefull.rbxl build ho rahi hai..."
& $rojo build -o (Join-Path $Root 'Housefull.rbxl')
if ($LASTEXITCODE -ne 0) { Warn "Build fail hui. Upar ka error dekho."; exit 1 }
Ok "Housefull.rbxl ready"

# ---------- 3. Rojo plugin (Plugins folder me direct) ----------
$PluginDir = Join-Path $env:LOCALAPPDATA 'Roblox\Plugins'
New-Item -ItemType Directory -Force -Path $PluginDir | Out-Null
$PluginFile = Join-Path $PluginDir 'Rojo.rbxm'
Info "Rojo plugin install..."
& $rojo plugin install 2>&1 | Out-Null
if (-not (Test-Path $PluginFile)) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri "https://github.com/rojo-rbx/rojo/releases/download/v$RojoVersion/Rojo.rbxm" -OutFile $PluginFile -UseBasicParsing
    } catch { Warn "Plugin download fail: $($_.Exception.Message)" }
}
if (Test-Path $PluginFile) { Ok "Rojo plugin: $PluginFile" } else { Warn "Plugin install nahi hua." }

# ---------- 4. Studio dhoondo / install karo / kholo ----------
function Find-Studio {
    $roots = @(
        (Join-Path $env:LOCALAPPDATA 'Roblox\Versions'),
        (Join-Path $env:ProgramFiles 'Roblox\Versions'),
        (Join-Path ${env:ProgramFiles(x86)} 'Roblox\Versions')
    )
    foreach ($r in $roots) {
        if ($r -and (Test-Path $r)) {
            $f = Get-ChildItem $r -Recurse -Filter 'RobloxStudioBeta.exe' -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($f) { return $f }
        }
    }
    return $null
}

$studio = Find-Studio
if (-not $studio) {
    Info "Roblox Studio installed nahi hai. Install kar raha hoon (1-3 min)..."
    $lnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Roblox\Roblox Studio.lnk'
    $installer = Join-Path $env:TEMP 'RobloxStudioInstaller.exe'
    if (Test-Path $lnk) {
        Info "Studio launcher maujood hai, wahi chala raha hoon (agar 'Forbidden' aaye to VPN ON karo)..."
        Start-Process -FilePath $lnk
    } else { try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri 'https://setup.rbxcdn.com/RobloxStudioLauncherBeta.exe' -OutFile $installer -UseBasicParsing
        Start-Process -FilePath $installer
    } catch {
        Warn "Installer download fail: $($_.Exception.Message)"
        $wg = Get-Command winget -ErrorAction SilentlyContinue
        if ($wg) { Info "winget try kar raha hoon..."; & winget install -e --id Roblox.RobloxStudio --accept-package-agreements --accept-source-agreements }
    } }
    for ($i = 0; $i -lt 60 -and -not $studio; $i++) {
        Start-Sleep -Seconds 5
        $studio = Find-Studio
    }
    if ($studio) { Ok "Studio install ho gaya" } else { Warn "Studio install nahi dikha. Installer window me jo bole wo karo (login/Install), phir script dobara chalao." }
}

$rbxl = Join-Path $Root 'Housefull.rbxl'
if ($studio) {
    Info "Studio: $($studio.FullName)"
    Start-Process -FilePath $studio.FullName -ArgumentList ('"' + $rbxl + '"')
} else {
    Info "Studio path nahi mila, file association se khol raha hoon..."
    try { Start-Process -FilePath $rbxl } catch { Warn "Khud Housefull.rbxl double-click karo." }
}

# ---------- 5. Serve ----------
Write-Host ""
Write-Host "==================== AGLE STEPS ====================" -ForegroundColor Green
Write-Host " 1) Studio khulne ke baad Plugins tab -> Rojo -> Connect (sirf ye click haath se; Studio restart karna pade to ek baar karo)"
Write-Host " 2) Pehli baar: Home -> Game Settings -> Security -> 'Enable Studio Access to API Services' ON (save data ke liye)"
Write-Host " 3) F5 dabao (Play) - game test karo"
Write-Host " 4) Code badlo to save karte hi Studio me sync hoga"
Write-Host " Band karne ke liye: Ctrl+C"
Write-Host "====================================================" -ForegroundColor Green
Write-Host ""
Info "rojo serve chal raha hai..."
& $rojo serve