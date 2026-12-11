$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$u = 'vp53918744'
(& $a -s $d shell input swipe 640 525 640 525 800) | Out-Null
Start-Sleep -Seconds 4
(& $a -s $d shell input text $u) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/m1.png) | Out-Null
(& $a -s $d pull /sdcard/m1.png C:\px-signup\shots\m1.png) 2>&1 | Out-Null
"typed=$u m1=" + (Get-Item 'C:\px-signup\shots\m1.png').Length
