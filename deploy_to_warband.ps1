<#
.SYNOPSIS
    Deploys the compiled WarbandTogether NativeCoop parity .txt files into your Mount & Blade: Warband installation.
.DESCRIPTION
    Auto-detects Steam Warband installation (via registry and libraryfolders.vdf) or accepts -GameDir.
    Automatically backs up existing Modules\NativeCoop\*.txt files before overwriting.
    Never modifies any C/DLL/WSE2 binaries — pure drop-in module-system .txt update.
.EXAMPLE
    .\deploy_to_warband.ps1
    .\deploy_to_warband.ps1 -GameDir "D:\Games\MountBlade Warband"
#>
param(
    [string]$GameDir = "",
    [string]$ModuleName = "NativeCoop"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BuildOut = Join-Path $RepoRoot "build_out\NativeCoop"

if (-not (Test-Path $BuildOut)) {
    Write-Error "Build output folder not found at: $BuildOut. Run 'python tools\verify_coop_module.py' first."
    exit 1
}

if ([string]::IsNullOrWhiteSpace($GameDir)) {
    $candidates = @()
    $steamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
    if ($steamPath) {
        $candidates += Join-Path $steamPath "steamapps\common\MountBlade Warband"
        $vdf = Join-Path $steamPath "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) {
            Get-Content $vdf | ForEach-Object {
                if ($_ -match '"path"\s+"([^"]+)"') {
                    $lib = $matches[1] -replace '\\\\', '\'
                    $candidates += Join-Path $lib "steamapps\common\MountBlade Warband"
                }
            }
        }
    }
    $candidates += @(
        "C:\Program Files (x86)\Steam\steamapps\common\MountBlade Warband",
        "D:\SteamLibrary\steamapps\common\MountBlade Warband",
        "E:\SteamLibrary\steamapps\common\MountBlade Warband",
        "F:\SteamLibrary\steamapps\common\MountBlade Warband",
        "C:\GOG Games\Mount & Blade - Warband"
    )
    foreach ($c in $candidates) {
        if (Test-Path (Join-Path $c "Modules\$ModuleName")) {
            $GameDir = $c
            break
        }
    }
}

if ([string]::IsNullOrWhiteSpace($GameDir)) {
    Write-Host "Could not auto-detect Mount & Blade: Warband with Modules\$ModuleName installed." -ForegroundColor Yellow
    Write-Host "Install the base WarbandTogether release first (so static assets + WSE2 1145 + DLLs exist), then run:" -ForegroundColor Yellow
    Write-Host "  .\deploy_to_warband.ps1 -GameDir `"<path to MountBlade Warband>`"" -ForegroundColor Cyan
    exit 1
}

$TargetDir = Join-Path $GameDir "Modules\$ModuleName"
if (-not (Test-Path $TargetDir)) {
    Write-Error "Target module folder does not exist: $TargetDir"
    exit 1
}

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-Path $TargetDir "backup_$Timestamp"
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

$TxtFiles = Get-ChildItem -Path $BuildOut -Filter "*.txt"
if ($TxtFiles.Count -lt 25) {
    Write-Error "Expected compiled .txt files in $BuildOut, found only $($TxtFiles.Count)."
    exit 1
}

Write-Host "Backing up existing .txt files to $BackupDir ..." -ForegroundColor Cyan
foreach ($f in $TxtFiles) {
    $existing = Join-Path $TargetDir $f.Name
    if (Test-Path $existing) {
        Copy-Item -Path $existing -Destination (Join-Path $BackupDir $f.Name) -Force
    }
}

Write-Host "Deploying $($TxtFiles.Count) compiled module .txt files to $TargetDir ..." -ForegroundColor Green
foreach ($f in $TxtFiles) {
    Copy-Item -Path $f.FullName -Destination (Join-Path $TargetDir $f.Name) -Force
}

Write-Host "Done! Deployed successfully. Backup saved at: $BackupDir" -ForegroundColor Green
