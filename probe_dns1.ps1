$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- dns props ---"
(& $a -s $d shell getprop) | Select-String -Pattern 'dns' | Select-Object -First 6 | ForEach-Object { "  " + $_.Line.Trim() }
"--- resolve tests ---"
((& $a -s $d shell ping -c 1 -W 3 auth.roblox.com 2>&1) | Select-Object -Last 2) | ForEach-Object { "  auth: " + $_ }
((& $a -s $d shell ping -c 1 -W 3 silver.roblox.com 2>&1) | Select-Object -Last 2) | ForEach-Object { "  silver: " + $_ }
"--- tcp tests (no proxy) ---"
$s1 = 'printf "GET /v1/users/1 HTTP/1.0\r\nHost: users.roblox.com\r\n\r\n" | toybox nc -w 5 users.roblox.com 80; echo rc=$?'
$r1 = (& $a -s $d shell $s1 2>&1) -join ' | '
"  users80=[" + $r1.Substring(0, [Math]::Min(200, $r1.Length)) + "]"
"--- root again ---"
(& $a -s $d root) | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 3
& $a connect $d | Out-Null
"id=[" + ((& $a -s $d shell id) -join '') + "]"
