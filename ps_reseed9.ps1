$ErrorActionPreference = 'SilentlyContinue'
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' }
"py_kill=" + @($py).Count | Out-File C:\px-signup\reseed9.txt -Encoding ascii
foreach ($x in $py) { Stop-Process -Id $x.ProcessId -Force }
Start-Sleep -Seconds 3
"wv_kill=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count | Out-File C:\px-signup\reseed9.txt -Append -Encoding ascii
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 5
$t = $env:TEMP
$old = Get-ChildItem $t -Directory -Filter 'wv2_live_*' -ErrorAction SilentlyContinue
"profiles_removed=" + @($old).Count | Out-File C:\px-signup\reseed9.txt -Append -Encoding ascii
foreach ($d in $old) { Remove-Item $d.FullName -Recurse -Force -ErrorAction SilentlyContinue }
"left=" + @(Get-ChildItem $t -Directory -Filter 'wv2_live_*' -ErrorAction SilentlyContinue).Count | Out-File C:\px-signup\reseed9.txt -Append -Encoding ascii
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c C:\px-signup\cdp_loop_tpl9.bat' }
"wmi_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId | Out-File C:\px-signup\reseed9.txt -Append -Encoding ascii
