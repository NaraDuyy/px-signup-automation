"--- versions dir ---"
$root = Join-Path $env:LOCALAPPDATA "Roblox\Versions"
if (Test-Path $root) { Get-ChildItem $root -Directory | ForEach-Object { $exe = Join-Path $_.FullName "RobloxPlayerBeta.exe"; $_.Name + " beta=" + (Test-Path $exe) } } else { "no Versions dir" }
"--- protocol handler ---"
foreach ($s in "roblox-player","roblox") { $p = "HKCU:\Software\Classes\$s\shell\open\command"; if (Test-Path $p) { ($s + " = " + (Get-ItemProperty $p)."(default)") } else { $s + " MISSING" } }
"--- process ---"
"roblox_procs=" + @(Get-Process RobloxPlayerBeta -EA SilentlyContinue).Count
"--- gpu ---"
(Get-CimInstance Win32_VideoController | Select-Object -First 1).Name
