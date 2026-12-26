<#
.SYNOPSIS
    Installs portable Python 2.7.18 into .tools\python27, runs verify_coop_module.py,
    and updates compiled\NativeCoop\*.txt.
.DESCRIPTION
    Use this script on a new PC if you want to edit the Warband module system (.py files)
    and recompile cleanly without touching your system Python installation.
#>
$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$ToolsDir = Join-Path $RepoRoot ".tools"
$Py27Dir = Join-Path $ToolsDir "python27"
$Py27Exe = Join-Path $Py27Dir "python.exe"

if (-not (Test-Path $Py27Exe)) {
    New-Item -ItemType Directory -Force -Path $ToolsDir | Out-Null
    $MsiUrl = "https://www.python.org/ftp/python/2.7.18/python-2.7.18.amd64.msi"
    $MsiPath = Join-Path $env:TEMP "python-2.7.18.amd64.msi"

    Write-Host "Downloading portable Python 2.7.18..." -ForegroundColor Cyan
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $MsiUrl -OutFile $MsiPath -UseBasicParsing

    Write-Host "Extracting Python 2.7.18 to $Py27Dir ..." -ForegroundColor Cyan
    $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList "/a `"$MsiPath`" /qn TARGETDIR=`"$Py27Dir`"" -Wait -PassThru
    if ($proc.ExitCode -ne 0) {
        Write-Error "msiexec failed with exit code $($proc.ExitCode)"
        exit $proc.ExitCode
    }
    Remove-Item -Path $MsiPath -Force -ErrorAction SilentlyContinue
}

if (-not (Test-Path $Py27Exe)) {
    Write-Error "Portable Python 2.7 executable not found at $Py27Exe"
    exit 1
}

Write-Host "Running verify_coop_module.py..." -ForegroundColor Cyan
& python (Join-Path $RepoRoot "tools\verify_coop_module.py")
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$BuildOut = Join-Path $RepoRoot "build_out\NativeCoop"
$CompiledDir = Join-Path $RepoRoot "compiled\NativeCoop"
if (Test-Path $BuildOut) {
    New-Item -ItemType Directory -Force -Path $CompiledDir | Out-Null
    Copy-Item -Path (Join-Path $BuildOut "*.txt") -Destination $CompiledDir -Force
    Write-Host "Synced compiled .txt files to $CompiledDir" -ForegroundColor Green
}
