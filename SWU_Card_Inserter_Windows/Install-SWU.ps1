$ErrorActionPreference = "Stop"

$ScriptName = "SWU_Card_Inserter.lua"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Src = Join-Path $Here $ScriptName

$DestDir = Join-Path $env:APPDATA "Blackmagic Design\DaVinci Resolve\Fusion\Scripts\Utility"
$Dest = Join-Path $DestDir $ScriptName

$CacheDir = Join-Path $env:APPDATA "Blackmagic Design\DaVinci Resolve\SWU_Cards_Cache"

Write-Host "Installing $ScriptName"
Write-Host "From: $Src"
Write-Host "To:   $Dest"

if (-not (Test-Path $Src)) { throw "Script not found: $Src" }

New-Item -ItemType Directory -Force -Path $DestDir | Out-Null
Copy-Item -Force $Src $Dest

New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null

Write-Host ""
Write-Host "Done."
Write-Host "Restart DaVinci Resolve to see it under Workspace -> Scripts -> Utility."
