$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 640 300 640 650 500) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/m2.png) | Out-Null
(& $a -s $d pull /sdcard/m2.png 'C:\px-signup\m2.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\m2.png').Length
