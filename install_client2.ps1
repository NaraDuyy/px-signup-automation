$ErrorActionPreference = "Stop"
Get-Process RobloxPlayerLauncher -ErrorAction SilentlyContinue | Stop-Process -Force
$ver = "version-2c6fd5e09aaf4cfa"
$dest = Join-Path $env:LOCALAPPDATA ("Roblox\Versions\" + $ver)
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$zip = "C:\px-signup\rbxapp.zip"
curl.exe -s -A "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/141.0.0.0" -o $zip "https://setup.rbxcdn.com/$ver-RobloxApp.zip"
"zip_bytes=" + (Get-Item $zip).Length
Expand-Archive -Path $zip -DestinationPath $dest -Force
$exe = Join-Path $dest "RobloxPlayerBeta.exe"
"exe_present=" + (Test-Path $exe)
$key = "HKCU:\Software\Classes\roblox-player\shell\open\command"
New-Item -Path $key -Force | Out-Null
Set-ItemProperty -Path $key -Name "(default)" -Value ('"' + $exe + '" "%1"')
"protocol_set=" + (Test-Path $key)
