$pat = 'cdp_loop|run_cdp_live|webview2_host|stealth_driver'
$procs = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match $pat }
foreach ($p in $procs) { & taskkill.exe /F /T /PID $p.ProcessId 2>&1 | Out-Null }
Start-Sleep -Seconds 4
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c C:\px-signup\cdp_loop_tpl.bat' }
"wmi_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
