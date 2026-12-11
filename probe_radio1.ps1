$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- radio state before ---"
"airplane=[" + ((& $a -s $d shell settings get global airplane_mode_on) -join '') + "]"
"wifi_enabled=[" + ((& $a -s $d shell settings get global wifi_on) -join '') + "]"
"ip_before=[" + (((& $a -s $d shell ip -4 addr show wlan0) | Select-String 'inet ') -join '') + "]"
"--- turn radio on ---"
(& $a -s $d shell settings put global airplane_mode_on 0) | Out-Null
(& $a -s $d shell am broadcast -a android.intent.action.AIRPLANE_MODE --ez state false) | Select-Object -Last 1 | ForEach-Object { "  bc: " + $_ }
(& $a -s $d shell svc wifi enable) | Out-Null
Start-Sleep -Seconds 12
"airplane_after=[" + ((& $a -s $d shell settings get global airplane_mode_on) -join '') + "]"
"ip_after=[" + (((& $a -s $d shell ip -4 addr show wlan0) | Select-String 'inet ') -join '') + "]"
"route:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
"--- reachability retry ---"
$r = (& $a -s $d shell sh /data/local/tmp/t_conn.sh 2>&1) -join ' | '
"  nc=[" + $r.Substring(0, [Math]::Min(240, $r.Length)) + "]"
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 3 | ForEach-Object { "  " + $_ }
