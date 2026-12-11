$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
# 2021 -> 1995 : 26 downward drags, 1 year each
& $a -s $d shell 'for i in $(seq 1 26); do input swipe 571 850 571 950 250; done' | Out-Null
Start-Sleep -Seconds 3
& $a -s $d shell screencap -p /sdcard/r8.png | Out-Null
& $a -s $d pull /sdcard/r8.png 'C:\px-signup\r8.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r8.png').Length
