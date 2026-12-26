<#
.SYNOPSIS
    Installs or updates WarbandTogether (Co-op Campaign Native Parity Edition — Wave 7) in your Mount & Blade: Warband folder.
.DESCRIPTION
    Auto-detects Steam Warband installation (via registry and libraryfolders.vdf) or accepts -GameDir.
    Uses build_out\NativeCoop\*.txt when available (fresh local build), falling back to compiled\NativeCoop\*.txt (included in repo).
    With -InstallFullMod, automatically downloads and extracts the base WarbandTogether v0.0.91 release
    (WSE2 rev-1145, warband_coop.asi, CoopWSEPlugin.dll, winmm.dll, static assets, launchers) before overlaying the Wave 7 .txt files.
    Automatically backs up existing Modules\NativeCoop\*.txt files before overwriting.
.EXAMPLE
    .\deploy_to_warband.ps1
    .\deploy_to_warband.ps1 -InstallFullMod
    .\deploy_to_warband.ps1 -GameDir "D:\Games\MountBlade Warband" -InstallFullMod
#>
param(
    [string]$GameDir = "",
    [string]$ModuleName = "NativeCoop",
    [switch]$InstallFullMod
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BuildOut = Join-Path $RepoRoot "build_out\NativeCoop"
$CompiledFallback = Join-Path $RepoRoot "compiled\NativeCoop"

if (Test-Path $BuildOut) {
    $SourceTxtDir = $BuildOut
} elseif (Test-Path $CompiledFallback) {
    $SourceTxtDir = $CompiledFallback
} else {
    Write-Error "Compiled .txt folder not found (checked $BuildOut and $CompiledFallback). Run 'python tools\verify_coop_module.py' first."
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
    if ([string]::IsNullOrWhiteSpace($GameDir)) {
        foreach ($c in $candidates) {
            if (Test-Path (Join-Path $c "mb_warband.exe")) {
                $GameDir = $c
                break
            }
        }
    }
}

if ([string]::IsNullOrWhiteSpace($GameDir)) {
    Write-Host "Could not auto-detect Mount & Blade: Warband installation." -ForegroundColor Yellow
    Write-Host "Run with an explicit path:" -ForegroundColor Yellow
    Write-Host "  .\deploy_to_warband.ps1 -GameDir `"<path to MountBlade Warband>`" -InstallFullMod" -ForegroundColor Cyan
    exit 1
}

$TargetDir = Join-Path $GameDir "Modules\$ModuleName"

if ($InstallFullMod) {
    $UpstreamUrl = "https://github.com/Night1099/WarbandTogether/releases/download/v0.0.91/WarbandTogether-v0.0.91.zip"
    $TempZip = Join-Path $env:TEMP "WarbandTogether-v0.0.91.zip"
    $TempExtract = Join-Path $env:TEMP "WarbandTogether-v0.0.91-extract"

    Write-Host "Downloading base WarbandTogether v0.0.91 release..." -ForegroundColor Cyan
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $UpstreamUrl -OutFile $TempZip -UseBasicParsing

    if (Test-Path $TempExtract) {
        Remove-Item -Path $TempExtract -Recurse -Force
    }
    Write-Host "Extracting base release..." -ForegroundColor Cyan
    Expand-Archive -Path $TempZip -DestinationPath $TempExtract -Force

    # Handle either root-level or single top-level subfolder inside the zip
    $ExtractRoot = $TempExtract
    if (-not (Test-Path (Join-Path $ExtractRoot "Modules\$ModuleName"))) {
        $sub = Get-ChildItem -Path $TempExtract -Directory | Where-Object { Test-Path (Join-Path $_.FullName "Modules\$ModuleName") } | Select-Object -First 1
        if ($sub) {
            $ExtractRoot = $sub.FullName
        }
    }
    if (-not (Test-Path (Join-Path $ExtractRoot "Modules\$ModuleName"))) {
        Write-Error "Unexpected release archive layout: Modules\$ModuleName not found inside $UpstreamUrl"
        exit 1
    }

    Write-Host "Installing base mod files into $GameDir ..." -ForegroundColor Cyan
    Copy-Item -Path (Join-Path $ExtractRoot "*") -Destination $GameDir -Recurse -Force

    Remove-Item -Path $TempExtract -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path $TempZip -Force -ErrorAction SilentlyContinue
}

if (-not (Test-Path $TargetDir)) {
    Write-Host "Target module folder does not exist: $TargetDir" -ForegroundColor Yellow
    Write-Host "Re-run with -InstallFullMod to download and install the base WarbandTogether release first:" -ForegroundColor Yellow
    Write-Host "  .\deploy_to_warband.ps1 -InstallFullMod" -ForegroundColor Cyan
    exit 1
}

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-Path $TargetDir "backup_$Timestamp"
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

$TxtFiles = Get-ChildItem -Path $SourceTxtDir -Filter "*.txt"
if ($TxtFiles.Count -lt 25) {
    Write-Error "Expected compiled .txt files in $SourceTxtDir, found only $($TxtFiles.Count)."
    exit 1
}

Write-Host "Source: $SourceTxtDir ($($TxtFiles.Count) files)" -ForegroundColor Cyan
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

$Changelog = Join-Path $RepoRoot "COOP_PARITY_CHANGELOG.md"
if (Test-Path $Changelog) {
    Copy-Item -Path $Changelog -Destination (Join-Path $GameDir "COOP_PARITY_CHANGELOG.md") -Force
}

Write-Host "Done! Deployed successfully. Backup saved at: $BackupDir" -ForegroundColor Green
