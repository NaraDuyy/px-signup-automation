$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 640 510 640 510 900) | Out-Null
Start-Sleep -Seconds 7
(& $a -s $d shell screencap -p /sdcard/l1.png) | Out-Null
(& $a -s $d pull /sdcard/l1.png C:\px-signup\shots\l1.png) 2>&1 | Out-Null
"l1=" + (Get-Item 'C:\px-signup\shots\l1.png').Length
