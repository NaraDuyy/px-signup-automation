$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell settings put global http_proxy ':0') | Out-Null
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 45
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/i1.png) | Out-Null
(& $a -s $d pull /sdcard/i1.png 'C:\px-signup\i1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\i1.png').Length
