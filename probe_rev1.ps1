$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- relay alive? ---"
(netstat -ano | Select-String ':18080\s') | Select-Object -First 2 | ForEach-Object { "  " + $_.Line.Trim() }
"--- adb ---"
(& $a connect $d) | ForEach-Object { "  " + $_ }
$ok = $false
for ($i = 1; $i -le 8; $i++) { $e = (& $a -s $d shell echo ok 2>&1) -join ''; if ($e.Trim() -eq 'ok') { $ok = $true; break }; Start-Sleep -Seconds 3 }
"adb_ok=$ok"
if ($ok) {
    "--- reverse ---"
    (& $a -s $d reverse --remove-all) | Out-Null
    (& $a -s $d reverse tcp:18080 tcp:18080) | ForEach-Object { "  " + $_ }
    (& $a -s $d reverse --list) | ForEach-Object { "  list: " + $_ }
    "--- proxy -> loopback (via reverse) ---"
    (& $a -s $d shell settings put global http_proxy '127.0.0.1:18080') | Out-Null
    "http_proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
    "--- launch app ---"
    (& $a -s $d shell am force-stop com.roblox.client) | Out-Null
    Start-Sleep -Seconds 2
    (& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
    Start-Sleep -Seconds 25
    "focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
    (& $a -s $d shell screencap -p /sdcard/q1.png) | Out-Null
    (& $a -s $d pull /sdcard/q1.png 'C:\px-signup\q1.png') | Out-Null
    "shot=" + (Get-Item 'C:\px-signup\q1.png').Length
    "--- app http ---"
    (& $a -s $d logcat -d -t 300) | Select-String -Pattern 'HttpRequest|HttpResponse|Proxy|proxy' | Select-Object -Last 6 | ForEach-Object { "  " + $_.Line }
}
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 10 | ForEach-Object { "  " + $_ }
