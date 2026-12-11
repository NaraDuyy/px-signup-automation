$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
Start-Sleep -Seconds 25
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/e2.png) | Out-Null
(& $a -s $d pull /sdcard/e2.png 'C:\px-signup\e2.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\e2.png').Length
"--- app http statuses ---"
(& $a -s $d logcat -d -t 600) | Select-String -Pattern 'HttpResponse.*status' | Select-Object -Last 6 | ForEach-Object { "  " + ($_.Line -replace '.*url:\{','url{').Substring(0,[Math]::Min(150,($_.Line -replace '.*url:\{','url{').Length)) }
"--- relay tail ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
