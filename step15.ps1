$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 370 300 370 240 700) | Out-Null
Start-Sleep -Milliseconds 900
(& $a -s $d shell input swipe 950 300 950 240 700) | Out-Null
Start-Sleep -Milliseconds 900
(& $a -s $d shell input swipe 950 300 950 240 700) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/i1.png) | Out-Null
(& $a -s $d pull /sdcard/i1.png C:\px-signup\shots\i1.png) 2>&1 | Out-Null
"i1=" + (Get-Item 'C:\px-signup\shots\i1.png').Length
