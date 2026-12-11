$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input swipe 360 229 360 229 12000 | Out-Null
Start-Sleep -Seconds 4
& $a -s $d shell screencap -p /sdcard/r11.png | Out-Null
& $a -s $d pull /sdcard/r11.png 'C:\px-signup\r11.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r11.png').Length
