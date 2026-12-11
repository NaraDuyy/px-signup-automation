$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a connect $d) | Out-Null
(& $a -s $d shell pm clear com.roblox.client) | Out-Null
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1) | Out-Null
Start-Sleep -Seconds 55
(& $a -s $d shell screencap -p /sdcard/s1.png) | Out-Null
(& $a -s $d pull /sdcard/s1.png C:\px-signup\shots\s1.png) 2>&1 | Out-Null
"landing_shot=" + (Test-Path 'C:\px-signup\shots\s1.png')
