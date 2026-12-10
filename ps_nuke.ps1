$pat = 'cdp_loop|run_cdp_live|webview2_host|stealth_driver'
$procs = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match $pat }
"matched=" + @($procs).Count
foreach ($p in $procs) {
    & taskkill.exe /F /T /PID $p.ProcessId 2>&1 | Out-Null
}
Start-Sleep -Seconds 4
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$left = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match $pat }
"left=" + @($left).Count
foreach ($p in $left) { "still pid=" + $p.ProcessId + " sess=" + $p.SessionId + " " + $p.CommandLine.Substring(0, [Math]::Min(90, $p.CommandLine.Length)) }
