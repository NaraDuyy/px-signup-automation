$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 640 400 640 400 900) | Out-Null
Start-Sleep -Seconds 9
(& $a -s $d shell screencap -p /sdcard/o1.png) | Out-Null
(& $a -s $d pull /sdcard/o1.png C:\px-signup\shots\o1.png) 2>&1 | Out-Null
"o1=" + (Get-Item 'C:\px-signup\shots\o1.png').Length
