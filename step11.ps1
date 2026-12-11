$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 402) | Out-Null
Start-Sleep -Seconds 6
(& $a -s $d shell screencap -p /sdcard/f1.png) | Out-Null
(& $a -s $d pull /sdcard/f1.png C:\px-signup\shots\f1.png) 2>&1 | Out-Null
"f1=" + (Test-Path 'C:\px-signup\shots\f1.png')
