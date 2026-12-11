$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input tap 571 861 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell screencap -p /sdcard/r5.png | Out-Null
& $a -s $d pull /sdcard/r5.png 'C:\px-signup\r5.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r5.png').Length
