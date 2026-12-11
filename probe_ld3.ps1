$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- direct internet (no proxy) ---"
$ip = & curl.exe -s --noproxy '*' --max-time 12 https://api.ipify.org
"host_public_ip=$ip"
$rbx = & curl.exe -s -o NUL -w "%{http_code}" --noproxy '*' --max-time 15 https://www.roblox.com/
"roblox_direct_http=$rbx"
"--- ldconsole commands ---"
$h = & "$ld\ldconsole.exe" help 2>&1
($h | Select-String -Pattern 'proxy|modify|installapp|adb|launch' -SimpleMatch) | ForEach-Object { "  " + $_.Line.Trim() }
"--- instance adb ---"
& "$ld\ldconsole.exe" adb --name rb1 --command "shell getprop ro.build.version.release"
& "$ld\ldconsole.exe" adb --name rb1 --command "shell ping -c 1 -W 3 8.8.8.8"
"--- instance network via android ---"
& "$ld\ldconsole.exe" adb --name rb1 --command "shell settings get global http_proxy"
