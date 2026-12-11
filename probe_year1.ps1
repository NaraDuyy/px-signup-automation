$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input swipe 571 1150 571 700 400 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell input swipe 571 1150 571 700 400 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell screencap -p /sdcard/r4.png | Out-Null
& $a -s $d pull /sdcard/r4.png 'C:\px-signup\r4.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r4.png').Length
