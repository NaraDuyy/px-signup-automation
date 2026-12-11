$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- clear proxy ---"
(& $a -s $d shell settings put global http_proxy ':0') | Out-Null
"proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"--- nc availability ---"
"nc=[" + ((& $a -s $d shell which nc) -join '') + "]"
"toybox_nc=[" + (((& $a -s $d shell toybox) -join ' ') -match 'nc') + "]"
"--- reboot ---"
(& $a -s $d reboot) | Out-Null
Start-Sleep -Seconds 10
$ok = $false
for ($i = 1; $i -le 40; $i++) {
    Start-Sleep -Seconds 6
    (& $a connect $d) | Out-Null
    $b = (& $a -s $d shell getprop sys.boot_completed 2>&1) -join ''
    if ($b.Trim() -eq '1') { $ok = $true; "booted after " + ($i*6) + "s"; break }
}
"boot_ok=$ok"
if ($ok) {
    "proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
    (& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
    Start-Sleep -Seconds 25
    "focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
    (& $a -s $d shell screencap -p /sdcard/b1.png) | Out-Null
    (& $a -s $d pull /sdcard/b1.png 'C:\px-signup\b1.png') | Out-Null
    "shot=" + (Get-Item 'C:\px-signup\b1.png').Length
}
