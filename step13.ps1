$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 160 194) | Out-Null
Start-Sleep -Seconds 5
(& $a -s $d shell screencap -p /sdcard/g1.png) | Out-Null
(& $a -s $d pull /sdcard/g1.png C:\px-signup\shots\g1.png) 2>&1 | Out-Null
"g1=" + (Test-Path 'C:\px-signup\shots\g1.png')
