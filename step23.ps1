$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 632 292 648 300 10000) | Out-Null
Start-Sleep -Seconds 7
(& $a -s $d shell screencap -p /sdcard/r1.png) | Out-Null
(& $a -s $d pull /sdcard/r1.png C:\px-signup\shots\r1.png) 2>&1 | Out-Null
"r1=" + (Get-Item 'C:\px-signup\shots\r1.png').Length
