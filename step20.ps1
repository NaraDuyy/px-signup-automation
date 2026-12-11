$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 640 600 640 300 600) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/n1.png) | Out-Null
(& $a -s $d pull /sdcard/n1.png C:\px-signup\shots\n1.png) 2>&1 | Out-Null
"n1=" + (Get-Item 'C:\px-signup\shots\n1.png').Length
