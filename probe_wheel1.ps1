$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 960 150 960 550 500) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/k2.png) | Out-Null
(& $a -s $d pull /sdcard/k2.png 'C:\px-signup\k2.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\k2.png').Length
