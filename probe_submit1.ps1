$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d logcat -c | Out-Null
& $a -s $d shell input tap 360 774 | Out-Null
Start-Sleep -Seconds 12
& $a -s $d shell screencap -p /sdcard/r10.png | Out-Null
& $a -s $d pull /sdcard/r10.png 'C:\px-signup\r10.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r10.png').Length
"--- http trace ---"
(& $a -s $d logcat -d -t 200) | Select-String -Pattern 'HttpTrace|signup|challenge|status:|DFLog' | Select-Object -First 14 | ForEach-Object { "  " + $_.Line }
