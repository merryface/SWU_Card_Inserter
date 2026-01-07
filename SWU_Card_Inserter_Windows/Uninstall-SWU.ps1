$ErrorActionPreference = "Stop"

$ScriptName = "SWU_Card_Inserter.lua"
$DestDir = Join-Path $env:APPDATA "Blackmagic Design\DaVinci Resolve\Fusion\Scripts\Utility"
$Dest = Join-Path $DestDir $ScriptName

Write-Host "Removing $Dest"
Remove-Item -Force -ErrorAction SilentlyContinue $Dest

Write-Host "Done. Cache not removed."
