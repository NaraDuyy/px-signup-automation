$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- clear proxy (delete + :0) ---"
(& $a -s $d shell settings delete global http_proxy) | ForEach-Object { "  del: " + $_ }
(& $a -s $d shell settings put global http_proxy ':0') | Out-Null
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"host=[" + ((& $a -s $d shell settings get global global_http_proxy_host) -join '') + "]"
"--- reachability probe on device ---"
(& $a -s $d push 'C:\px-signup\t_conn.sh' /data/local/tmp/t_conn.sh) | Select-Object -Last 1 | ForEach-Object { "  push: " + $_ }
(& $a -s $d shell chmod 755 /data/local/tmp/t_conn.sh) | Out-Null
$r = (& $a -s $d shell sh /data/local/tmp/t_conn.sh 2>&1) -join ' | '
"  nc=[" + $r.Substring(0, [Math]::Min(240, $r.Length)) + "]"
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 2 | ForEach-Object { "  " + $_ }
"--- app render with no proxy ---"
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 30
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/c1.png) | Out-Null
(& $a -s $d pull /sdcard/c1.png 'C:\px-signup\c1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\c1.png').Length
