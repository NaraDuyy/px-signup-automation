$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
"--- relay self-test ---"
$code = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 20 -x 'http://127.0.0.1:18080' 'https://api.ipify.org') -join ''
$ip = (& curl.exe -s --max-time 20 -x 'http://127.0.0.1:18080' 'https://api.ipify.org') -join ''
"relay code=$code exit=$ip"
"--- ld state ---"
(& $lc list2) | ForEach-Object { "  " + $_ }
Get-Content 'C:\px-signup\ldlaunch3.out' -ErrorAction SilentlyContinue | Select-Object -Last 3 | ForEach-Object { "  out: " + $_ }
"--- procs/ports ---"
Get-Process Ld9BoxHeadless,dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id }
(netstat -ano | Select-String ':55[0-9][0-9]') | Select-Object -First 4 | ForEach-Object { "  " + $_.Line.Trim() }
"--- relay log tail ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
