$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 509) | Out-Null
Start-Sleep -Seconds 5
(& $a -s $d shell screencap -p /sdcard/l1.png) | Out-Null
(& $a -s $d pull /sdcard/l1.png 'C:\px-signup\l1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\l1.png').Length
