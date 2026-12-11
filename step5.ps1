$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 510) | Out-Null
Start-Sleep -Seconds 6
(& $a -s $d shell screencap -p /sdcard/s5.png) | Out-Null
(& $a -s $d pull /sdcard/s5.png C:\px-signup\shots\s5.png) 2>&1 | Out-Null
"shot5=" + (Test-Path 'C:\px-signup\shots\s5.png')
