$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a connect $d) | Out-Null
Start-Sleep -Seconds 2
"id=[" + ((& $a -s $d shell id) -join '') + "]"
"route:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
$rt = ((& $a -s $d shell ip route) -join ' ')
if ($rt -notmatch 'default') {
    (& $a -s $d shell ip route add default via 172.16.1.1 dev wlan0) | ForEach-Object { "  add: " + $_ }
    "route2:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
}
"ping_gw:"; ((& $a -s $d shell ping -c 1 -W 2 172.16.1.1 2>&1) | Select-Object -Last 2) | ForEach-Object { "  " + $_ }
"ping_lan:"; ((& $a -s $d shell ping -c 1 -W 2 172.168.1.228 2>&1) | Select-Object -Last 2) | ForEach-Object { "  " + $_ }
"--- nc gw ---"
$r1 = (& $a -s $d shell sh /data/local/tmp/t_conn.sh 2>&1) -join ' | '
"  " + $r1.Substring(0, [Math]::Min(160, $r1.Length))
"--- nc host lan ---"
$s = 'printf "CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n" | toybox nc -w 4 172.168.1.228 18080; echo rc=$?'
$r = (& $a -s $d shell $s 2>&1) -join ' | '
"  " + $r.Substring(0, [Math]::Min(200, $r.Length))
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
"--- internet check ---"
(& $a -s $d shell ping -c 1 -W 3 8.8.8.8 2>&1) | Select-Object -Last 2 | ForEach-Object { "  " + $_ }
