$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"id=[" + ((& $a -s $d shell id) -join '') + "]"
"dns=[" + ((& $a -s $d shell getprop net.dns1) -join '') + "]"
"--- add default route ---"
(& $a -s $d shell ip route add default via 172.16.1.1 dev wlan0) | ForEach-Object { "  add: " + $_ }
(& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
"--- arp/gw ---"
((& $a -s $d shell ping -c 1 -W 2 172.16.1.1 2>&1) | Select-Object -Last 2) | ForEach-Object { "  " + $_ }
"--- relay reach ---"
$r = (& $a -s $d shell sh /data/local/tmp/t_conn.sh 2>&1) -join ' | '
"  nc=[" + $r.Substring(0, [Math]::Min(160, $r.Length)) + "]"
"--- internet ---"
((& $a -s $d shell ping -c 1 -W 3 8.8.8.8 2>&1) | Select-Object -Last 2) | ForEach-Object { "  " + $_ }
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 3 | ForEach-Object { "  " + $_ }
