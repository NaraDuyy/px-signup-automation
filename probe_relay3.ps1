$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- listeners ---"
(netstat -ano | Select-String ':18080\s') | ForEach-Object { "  " + $_.Line.Trim() }
"--- relay procs ---"
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_aw' } | ForEach-Object { "  pid=" + $_.ProcessId + " cmd=" + $_.CommandLine }
"--- relay err ---"
Get-Content 'C:\px-signup\relay.err' -ErrorAction SilentlyContinue | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
"--- firewall rule ---"
(netsh advfirewall firewall show rule name=hermes_relay_18080) | Select-String 'Enabled|Profiles|LocalPort|Action' | ForEach-Object { "  " + $_.Line.Trim() }
"--- device -> relay ---"
$s = 'printf "CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n" | toybox nc -w 5 172.168.1.228 18080; echo rc=$?'
$r = (& $a -s $d shell $s 2>&1) -join ' | '
"  [" + $r.Substring(0, [Math]::Min(180, $r.Length)) + "]"
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 3 | ForEach-Object { "  " + $_ }
