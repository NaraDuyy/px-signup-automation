$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 950 400 950 430 3000) | Out-Null
Start-Sleep -Seconds 4
(& $a -s $d shell screencap -p /sdcard/c1.png) | Out-Null
(& $a -s $d pull /sdcard/c1.png C:\px-signup\shots\c1.png) 2>&1 | Out-Null
"c1=" + (Test-Path 'C:\px-signup\shots\c1.png')
