$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- host LAN ips ---"
$lan = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.|100\.)' -and $_.PrefixOrigin -ne 'WellKnown' } | Select-Object -ExpandProperty IPAddress
$lan | ForEach-Object { "  " + $_ }
"--- root? ---"
(& $a -s $d root) | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 4
(& $a connect $d) | Out-Null
"id=[" + ((& $a -s $d shell id) -join '') + "]"
"--- wifi cycle ---"
(& $a -s $d shell svc wifi disable) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell svc wifi enable) | Out-Null
Start-Sleep -Seconds 15
"route1:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
$rt = ((& $a -s $d shell ip route) -join ' ')
if ($rt -notmatch 'default') {
    (& $a -s $d shell ip route add default via 172.16.1.1 dev wlan0) | ForEach-Object { "  add: " + $_ }
    "route2:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
}
"--- ping gw ---"
((& $a -s $d shell ping -c 1 -W 2 172.16.1.1 2>&1) | Select-Object -Last 2) | ForEach-Object { "  " + $_ }
"--- nc to host relay (gateway) ---"
$r1 = (& $a -s $d shell sh /data/local/tmp/t_conn.sh 2>&1) -join ' | '
"  gw=[" + $r1.Substring(0, [Math]::Min(160, $r1.Length)) + "]"
foreach ($ip in $lan) {
    $s = 'printf "CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n" | toybox nc -w 4 ' + $ip + ' 18080; echo rc=$?'
    $r = (& $a -s $d shell $s 2>&1) -join ' | '
    "  lan=" + $ip + " -> [" + $r.Substring(0, [Math]::Min(120, $r.Length)) + "]"
}
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
