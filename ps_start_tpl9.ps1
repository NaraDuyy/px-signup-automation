$ErrorActionPreference = 'SilentlyContinue'
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' }
"py_kill=" + @($py).Count
foreach ($x in $py) { Stop-Process -Id $x.ProcessId -Force }
Start-Sleep -Seconds 2
$w = Get-Process msedgewebview2 -ErrorAction SilentlyContinue
"wv_kill=" + @($w).Count
$w | Stop-Process -Force
Start-Sleep -Seconds 4
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c C:\px-signup\cdp_loop_tpl9.bat' }
"wmi_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
Start-Sleep -Seconds 6
"py_now=" + @(Get-CimInstance Win32_Process -Filter "Name='python.exe'").Count
"wv_now=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
