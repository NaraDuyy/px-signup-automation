$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell settings put global http_proxy '172.168.1.228:18080') | Out-Null
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"relay_lines_before=" + ((Get-Content 'C:\px-signup\relay.log').Count)
"--- tap Create Account ---"
(& $a -s $d shell input tap 640 401) | Out-Null
Start-Sleep -Seconds 14
(& $a -s $d shell screencap -p /sdcard/o1.png) | Out-Null
(& $a -s $d pull /sdcard/o1.png 'C:\px-signup\o1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\o1.png').Length
"--- logcat ---"
(& $a -s $d logcat -d -t 400) | Select-String -Pattern 'HttpResponse|Challenge|challenge|captcha|signup' | Select-Object -Last 10 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(190, $_.Line.Length)) }
"--- relay tail ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 8 | ForEach-Object { "  " + $_ }
