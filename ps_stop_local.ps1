$pat = 'run_cdp_live|webview2_host|stealth_driver'
$procs = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match $pat }
foreach ($p in $procs) { & taskkill.exe /F /T /PID $p.ProcessId 2>&1 | Out-Null }
Start-Sleep -Seconds 3
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
"wv2_left=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
"fleet_left=" + @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match $pat }).Count
