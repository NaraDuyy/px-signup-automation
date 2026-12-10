Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match 'cdp_loop\.bat|run_cdp_live\.py|webview2_host\.py|stealth_driver\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$act = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument '/c C:\px-signup\cdp_loop_alt.bat' -WorkingDirectory 'C:\px-signup'
$pr = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\ADMIN" -LogonType Interactive
Register-ScheduledTask -TaskName 'px_s1' -Action $act -Principal $pr -Force | Out-Null
Start-ScheduledTask -TaskName 'px_s1'
Start-Sleep -Seconds 6
$s = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'run_cdp_live\.py' } | Select-Object -First 3
foreach ($p in $s) { "pid=" + $p.ProcessId + " session=" + $p.SessionId }
