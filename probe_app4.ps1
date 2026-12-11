$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a connect $d) | Out-Null
"relay_before=" + ((Get-Content 'C:\px-signup\relay.log').Count)
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 45
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
"--- app proxy evidence ---"
(& $a -s $d logcat -d -t 400) | Select-String -Pattern 'proxy:|HttpResponse.*status' | Select-Object -Last 5 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(170, $_.Line.Length)) }
"relay_after=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
(& $a -s $d shell screencap -p /sdcard/p1x.png) | Out-Null
(& $a -s $d pull /sdcard/p1x.png 'C:\px-signup\p1x.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\p1x.png').Length
