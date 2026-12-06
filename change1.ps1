<#
 change8.ps1 - Housefull : GitHub-ready (README + LICENSE)
 Run from your project folder (after change7.ps1):
   .\change8.ps1
   .\change8.ps1 -Author "Your Name"

 What it does:
   1. Writes README.md (overwrites the small one from change1)
   2. Writes LICENSE (MIT)
   3. Makes sure .gitignore keeps build output out of the repo
   4. Prints the exact git commands to publish the repo
 It does NOT run git for you, so nothing is pushed by accident.
#>
param([string]$Author = "Housefull contributors")

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [System.IO.File]::WriteAllText($full, $Content.TrimStart("`r","`n").Replace("`r`n","`n"), $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

# ---------------------------------------------------------------
# README
# ---------------------------------------------------------------
Info "Step 1/4: README.md"

Write-ProjectFile 'README.md' @'
# Housefull

A Roblox house-building and decorating game made with [Rojo](https://rojo.space) and Luau.
Earn coins, take jobs, then buy and place furniture on your own plot.

## Features

- **Your own plot**: every player gets a plot with a small house and a name sign.
- **Coins**: collect spinning gold coins around the map, or take jobs.
- **Jobs**: *Courier* (run to a far beacon before time runs out) and *Cleanup* (collect trash). Back-to-back jobs give a streak bonus.
- **Furniture shop**: Chair, Table, Bed, Sofa, Bookshelf, Lamp, TV and Stand, Plant.
- **Placement preview**: a ghost follows your mouse, green means valid and red means blocked. Rotate, move and pick furniture back up.
- **Saving**: coins, owned furniture and placed furniture are stored with DataStore.
- **Server-authoritative**: purchases, placement and job progress are validated on the server.

## Controls

| Action | Input |
| --- | --- |
| Open / close shop | `B` or the Shop button |
| Rotate furniture while placing | `R` |
| Confirm placement | Left click (or the Place button) |
| Cancel placement | `X` |
| Pick up placed furniture | Hold `E` next to it |
| Move placed furniture | Hold `F` next to it |
| Start a job | Hold `E` at a job counter |

## Getting started

Requirements: Windows with PowerShell, [Roblox Studio](https://create.roblox.com), and the Rojo plugin for Studio.

```powershell
git clone https://github.com/<your-username>/housefull-roblox.git
cd housefull-roblox

# Install the toolchain (Rokit manages Rojo)
rokit install

# Live sync with Studio
rojo serve
```

Then in Roblox Studio: open a new place, click **Rojo > Connect**, and press **Play**.

To build a place file instead:

```powershell
rojo build -o Housefull.rbxl
```

> Saving only works in a published place with **Studio Access to API Services** enabled
> (Game Settings > Security). Without it the game still runs, it just won't save.

## Project structure

```
default.project.json        Rojo project (maps src/ into the game)
rokit.toml                  Tool versions (Rojo)
src/
  shared/                   Used by server and client
    Config.luau             Game settings
    Furniture.luau          Furniture catalog
    FurnitureMath.luau      Footprint / overlap helpers
    FurnitureBuilder.luau   Builds furniture models
    Jobs.luau               Job definitions and stations
  server/
    Main.server.luau        Server entry point
    Services/               DataService, PlotService, FurnitureService,
                            CoinService, CoinPad, JobService, LightingService
  client/
    Main.client.luau        Client entry point
    ShopUI.luau  HUD.luau  Placement.luau  JobsUI.luau
```

## Roadmap

- [ ] Sounds and UI polish
- [ ] More furniture, wall and floor decoration
- [ ] House upgrades (bigger house, more rooms)
- [ ] Visiting friends' houses

## License

MIT, see [LICENSE](LICENSE).
'@

# ---------------------------------------------------------------
# LICENSE
# ---------------------------------------------------------------
Info "Step 2/4: LICENSE"
$year = (Get-Date).Year

Write-ProjectFile 'LICENSE' @"
MIT License

Copyright (c) $year $Author

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"@

# ---------------------------------------------------------------
# .gitignore
# ---------------------------------------------------------------
Info "Step 3/4: .gitignore"
$gi = Join-Path $Root '.gitignore'
$wanted = @('*.rbxl', '*.rbxlx', '*.rbxl.lock', '*.rbxlx.lock', 'sourcemap.json', 'Packages/', 'build/', '.tools/')
$existing = if (Test-Path $gi) { Get-Content $gi } else { @() }
$missing = $wanted | Where-Object { $existing -notcontains $_ }
if ($missing) {
    Add-Content $gi ($missing -join "`n")
    Ok "Added to .gitignore: $($missing -join ', ')"
} else {
    Info ".gitignore already complete"
}

# ---------------------------------------------------------------
# Git instructions
# ---------------------------------------------------------------
Info "Step 4/4: Git check"
$gitOk = [bool](Get-Command git -ErrorAction SilentlyContinue)
if (-not $gitOk) {
    Warn "Git is not installed. Install it from https://git-scm.com/download/win and open a new PowerShell window."
} else {
    $top = (git rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -eq 0 -and $top) {
        $topWin = $top.Replace('/', '\')
        if ($topWin -ne $Root) {
            Warn "A parent folder is already a git repo: $topWin"
            Warn "Running 'git init' here would nest repos. Move Housefull out of it, or use a submodule."
        } else {
            Ok "This folder is already a git repo."
        }
    } else {
        Info "Not a git repo yet. The commands below will create one."
    }
}

Write-Host ""
Write-Host "Change 8 complete." -ForegroundColor Green
Write-Host ""
Write-Host "Publish to GitHub:" -ForegroundColor Cyan
Write-Host "  1. On github.com click New repository:"
Write-Host "       Name:        housefull-roblox"
Write-Host "       Visibility:  Public"
Write-Host "       Leave 'Add a README', '.gitignore' and 'license' UNTICKED"
Write-Host "       Description: Roblox house-building and decorating game made with Rojo and Luau: earn coins, take jobs, buy and place furniture on your own plot."
Write-Host "  2. In this folder run (replace <your-username>):"
Write-Host ""
Write-Host "       git init -b main"
Write-Host "       git add ."
Write-Host "       git commit -m `"Initial commit: Housefull foundation, plots, shop, placement, jobs`""
Write-Host "       git remote add origin https://github.com/<your-username>/housefull-roblox.git"
Write-Host "       git push -u origin main"
Write-Host ""
Write-Host "  3. On the repo page, click the gear next to About and add topics:"
Write-Host "       roblox, roblox-game, roblox-studio, luau, rojo, game-development"
Write-Host ""
Write-Host "Before pushing, check 'git status': it should NOT list Housefull.rbxl or .tools." -ForegroundColor Yellow
Write-Host "Next: change9.ps1 = sounds + UI polish (or more furniture / house upgrades)."