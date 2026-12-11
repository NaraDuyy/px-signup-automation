$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a connect $d) | ForEach-Object { "  conn: " + $_ }
$ok = $false
for ($i = 1; $i -le 10; $i++) {
    $e = (& $a -s $d shell echo ok 2>&1) -join ''
    if ($e.Trim() -eq 'ok') { $ok = $true; break }
    Start-Sleep -Seconds 4
}
"adb_ok=$ok"
"--- route ---"
(& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
"--- firewall rule for 18080 ---"
(netsh advfirewall firewall add rule name="hermes_relay_18080" dir=in action=allow protocol=TCP localport=18080 2>&1) | ForEach-Object { "  " + $_ }
"--- set device proxy ---"
(& $a -s $d shell settings put global http_proxy '172.16.1.1:18080' 2>&1) | ForEach-Object { "  " + $_ }
"http_proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"--- relaunch app ---"
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 20
"--- relay log tail ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 12 | ForEach-Object { "  " + $_ }
