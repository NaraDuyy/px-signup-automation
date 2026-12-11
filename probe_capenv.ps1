$ErrorActionPreference = 'SilentlyContinue'
$py = 'C:\Program Files\Python313\python.exe'
"mitmproxy:"
& $py -m pip show mitmproxy 2>&1 | Select-String -Pattern '^Name:|^Version:'
"fiddler_any:"
(Test-Path 'C:\Program Files (x86)\Fiddler') -or (Test-Path 'C:\Program Files\Fiddler')
"vigem_task_exists:"
$t = schtasks /query /tn px_vg5 2>&1
if ($t -match 'cannot find|ERROR') { "no px_vg5 task" } else { ($t | Select-Object -Last 3) -join ' | ' }
"client_procs=" + ((Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue) | Measure-Object).Count
"vg_srv_procs=" + ((Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv*' }) | Measure-Object).Count
"newest_roblox_log:"
(Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs\*.log" | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
"system_proxy:"
(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings').ProxyServer
"proxy_enable=" + (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings').ProxyEnable
