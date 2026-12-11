$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 584) | Out-Null
Start-Sleep -Seconds 14
(& $a -s $d shell screencap -p /sdcard/r8x.png) | Out-Null
(& $a -s $d pull /sdcard/r8x.png 'C:\px-signup\r8x.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r8x.png').Length
(& $a -s $d logcat -d -t 400) | Select-String -Pattern 'signup|SignUp|password|Password|DONE|home' | Select-Object -Last 6 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(170, $_.Line.Length)) }
"--- relay ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
