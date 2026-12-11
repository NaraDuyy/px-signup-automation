$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell 'rm -f /sdcard/ev.txt; (getevent -lt /dev/input/event2 > /sdcard/ev.txt 2>&1 &)' | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell input tap 360 229 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell 'pkill getevent' | Out-Null
Start-Sleep -Seconds 1
"--- raw events ---"
(& $a -s $d shell cat /sdcard/ev.txt) | Select-Object -First 25 | ForEach-Object { "  " + $_ }
