$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 640 296 640 296 10000) | Out-Null
Start-Sleep -Seconds 8
(& $a -s $d shell screencap -p /sdcard/q1.png) | Out-Null
(& $a -s $d pull /sdcard/q1.png C:\px-signup\shots\q1.png) 2>&1 | Out-Null
"q1=" + (Get-Item 'C:\px-signup\shots\q1.png').Length
