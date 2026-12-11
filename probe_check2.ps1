$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$ok = $false
for ($i = 1; $i -le 20; $i++) {
    & $a connect $d | Out-Null
    $e = (& $a -s $d shell echo ok 2>&1) -join ''
    if ($e.Trim() -eq 'ok') { $ok = $true; "adb_ok after " + ($i*5) + "s"; break }
    Start-Sleep -Seconds 5
}
"adb_ok=$ok"
if ($ok) {
    "boot=[" + ((& $a -s $d shell getprop sys.boot_completed) -join '') + "]"
    "airplane=[" + ((& $a -s $d shell settings get global airplane_mode_on) -join '') + "]"
    "route:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
    "gw=[" + ((& $a -s $d shell getprop dhcp.wlan0.gateway) -join '') + "]"
    "proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
    "--- launch app (no proxy) ---"
    (& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
    Start-Sleep -Seconds 35
    "focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
    (& $a -s $d shell screencap -p /sdcard/d1.png) | Out-Null
    (& $a -s $d pull /sdcard/d1.png 'C:\px-signup\d1.png') | Out-Null
    "shot=" + (Get-Item 'C:\px-signup\d1.png').Length
    "--- app http trace ---"
    (& $a -s $d logcat -d -t 400) | Select-String -Pattern 'HttpResponse|HttpRequest' | Select-Object -Last 4 | ForEach-Object { "  " + $_.Line }
}
