param([int]$Windows = 20)
# Move this host onto ColdProxies residential and set the window count.
$ErrorActionPreference = "SilentlyContinue"
$dir = 'C:\px-signup'

if (-not (Test-Path "$dir\proxy_vault.txt") -and (Test-Path "$dir\proxy.txt")) {
    Copy-Item "$dir\proxy.txt" "$dir\proxy_vault.txt" -Force
    "backed up old pool -> proxy_vault.txt"
}

& "C:\Program Files\Python313\python.exe" "$dir\cold_refill.py" 300 5

$bat = Get-Content "$dir\cdp_loop.bat" -Raw
$new = $bat -replace '--windows \d+', "--windows $Windows"
Set-Content "$dir\cdp_loop.bat" -Value $new -Encoding ASCII -NoNewline
"launcher: " + ((Select-String -Path "$dir\cdp_loop.bat" -Pattern 'windows \d+').Line)

& powershell -NoProfile -ExecutionPolicy Bypass -File "$dir\restart_fleet.ps1"
"restarted at " + (Get-Date).ToString("HH:mm:ss")
