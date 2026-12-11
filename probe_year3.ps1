$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input swipe 571 950 571 850 800 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell screencap -p /sdcard/r6.png | Out-Null
& $a -s $d pull /sdcard/r6.png 'C:\px-signup\r6.png' | Out-Null
"shot1=" + (Get-Item 'C:\px-signup\r6.png').Length
& $a -s $d shell input swipe 571 950 571 850 800 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell screencap -p /sdcard/r7.png | Out-Null
& $a -s $d pull /sdcard/r7.png 'C:\px-signup\r7.png' | Out-Null
"shot2=" + (Get-Item 'C:\px-signup\r7.png').Length
