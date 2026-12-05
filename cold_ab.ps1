# Switch hoang10 to ColdProxies at low volume (A/B against hoang9 on VaultProxies)
$ErrorActionPreference = "SilentlyContinue"
$dir = 'C:\px-signup'

# 1. keep the old pool so it can be restored with one copy
if (-not (Test-Path "$dir\proxy_vault.txt")) {
    Copy-Item "$dir\proxy.txt" "$dir\proxy_vault.txt" -Force
    "backed up old pool -> proxy_vault.txt"
}

# 2. generate ColdProxies lines (sticky US, 5 min)
& "C:\Program Files\Python313\python.exe" "$dir\cold_refill.py" 300 5

# 3. drop to 12 windows for the first day on a new pool
$bat = Get-Content "$dir\cdp_loop.bat" -Raw
$new = $bat -replace '--windows \d+', '--windows 12'
Set-Content "$dir\cdp_loop.bat" -Value $new -Encoding ASCII -NoNewline
"launcher now: " + ((Select-String -Path "$dir\cdp_loop.bat" -Pattern 'windows \d+').Line)

# 4. prove the new pool actually answers before restarting the fleet
$line = (Get-Content "$dir\proxy.txt" -First 1)
$env:HTTPS_PROXY = $line
try {
    $ip = (Invoke-RestMethod -Uri 'https://api.ipify.org?format=json' -TimeoutSec 25).ip
    "proxy sanity check ok, exit IP = $ip"
} catch {
    "proxy sanity check FAILED: " + $_.Exception.Message
}
$env:HTTPS_PROXY = $null

# 5. restart
& powershell -NoProfile -ExecutionPolicy Bypass -File "$dir\restart_fleet.ps1"
"restart issued"
