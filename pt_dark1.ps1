$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
(& $a connect $d) | Out-Null
(& $a -s $d shell input tap 360 375) | Out-Null
Start-Sleep -Seconds 4
(& $a -s $d shell screencap -p /sdcard/d1.png) | Out-Null
(& $a -s $d pull /sdcard/d1.png 'C:\px-signup\shots\dark_pick.png') | Out-Null
'dark_pick=' + (Get-Item 'C:\px-signup\shots\dark_pick.png').Length
