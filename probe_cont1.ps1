$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 401) | Out-Null
Start-Sleep -Seconds 5
(& $a -s $d shell screencap -p /sdcard/r4x.png) | Out-Null
(& $a -s $d pull /sdcard/r4x.png 'C:\px-signup\r4x.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r4x.png').Length
