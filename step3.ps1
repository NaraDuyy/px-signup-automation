$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 950 400 950 620 700) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/s3.png) | Out-Null
(& $a -s $d pull /sdcard/s3.png C:\px-signup\shots\s3.png) 2>&1 | Out-Null
"shot3=" + (Test-Path 'C:\px-signup\shots\s3.png')
