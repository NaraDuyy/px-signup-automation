$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"--- nc tools ---"
"which_nc=[" + ((& $a -s $d shell which nc) -join '') + "]"
$tb = ((& $a -s $d shell toybox) -join ' ')
"toybox_has_nc=" + ($tb -match '\bnc\b')
"--- PHASE A: no proxy, does app render? ---"
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 30
"focusA=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/b1.png) | Out-Null
(& $a -s $d pull /sdcard/b1.png 'C:\px-signup\b1.png') | Out-Null
"shotA=" + (Get-Item 'C:\px-signup\b1.png').Length
"relay_before=" + ((Get-Content 'C:\px-signup\relay.log').Count)
"--- reachability: guest -> host relay (CONNECT probe) ---"
if ($tb -match '\bnc\b') {
    $r = (& $a -s $d shell 'printf "CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n" | toybox nc -w 3 172.16.1.1 18080; echo rc=$?' 2>&1) -join ' '
    "  nc_out=[" + $r.Substring(0, [Math]::Min(200, $r.Length)) + "]"
} else {
    "  no nc on device"
}
Start-Sleep -Seconds 2
"relay_after_nc=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 3 | ForEach-Object { "  " + $_ }
