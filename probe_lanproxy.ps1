$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- nc host LAN relay ---"
$s = 'printf "CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n" | toybox nc -w 5 172.168.1.228 18080; echo rc=$?'
$r = (& $a -s $d shell $s 2>&1) -join ' | '
"  [" + $r.Substring(0, [Math]::Min(220, $r.Length)) + "]"
Start-Sleep -Seconds 2
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 3 | ForEach-Object { "  " + $_ }
"--- silence launcher crash dialog ---"
(& $a -s $d shell pm disable-user --user 0 amirz.rootless.nexuslauncher) | ForEach-Object { "  " + $_ }
"--- set proxy to LAN relay ---"
(& $a -s $d shell settings put global http_proxy '172.168.1.228:18080') | Out-Null
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"--- relaunch app ---"
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 35
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/e1.png) | Out-Null
(& $a -s $d pull /sdcard/e1.png 'C:\px-signup\e1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\e1.png').Length
"--- relay after app ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 10 | ForEach-Object { "  " + $_ }
