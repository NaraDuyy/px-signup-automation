$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 426) | Out-Null
Start-Sleep -Seconds 9
(& $a -s $d shell screencap -p /sdcard/s2.png) | Out-Null
(& $a -s $d pull /sdcard/s2.png C:\px-signup\shots\s2.png) 2>&1 | Out-Null
"shot2=" + (Test-Path 'C:\px-signup\shots\s2.png')
