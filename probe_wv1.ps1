$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"airplane=[" + ((& $a -s $d shell settings get global airplane_mode_on) -join '') + "]"
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"--- device direct reach: www.roblox.com:443 ---"
$s = 'printf "GET / HTTP/1.0\r\nHost: www.roblox.com\r\n\r\n" | toybox nc -w 6 www.roblox.com 443; echo rc=$?'
$r = (& $a -s $d shell $s 2>&1) -join ' | '
"  www443=[" + $r.Substring(0, [Math]::Min(160, $r.Length)) + "]"
"--- webview errors ---"
(& $a -s $d logcat -d -t 500) | Select-String -Pattern 'net::ERR|ERR_|chromium|WebView' | Select-Object -Last 8 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(170, $_.Line.Length)) }
"--- relay tail ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
(& $a -s $d shell screencap -p /sdcard/o2.png) | Out-Null
(& $a -s $d pull /sdcard/o2.png 'C:\px-signup\o2.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\o2.png').Length
