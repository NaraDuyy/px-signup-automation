$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $a kill-server | Out-Null
Start-Sleep -Seconds 2
"--- listeners ---"
(netstat -ano | Select-String ':555[0-9]|:55[0-9][0-9]') | Select-Object -First 6 | ForEach-Object { "  " + $_.Line.Trim() }
"--- vbox/dnplayer procs ---"
Get-Process Ld9BoxHeadless,dnplayer,LdVBoxHeadless -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " pid=" + $_.Id + " title=[" + $_.MainWindowTitle + "]" }
"--- adb connect ---"
foreach ($p in 5557, 5559) {
    $r = & $a connect ("127.0.0.1:" + $p) 2>&1
    "  " + ($r -join ' ')
}
"--- devices ---"
(& $a devices) | ForEach-Object { "  " + $_ }
$d = $null
foreach ($p in 5557, 5559) {
    $st = (& $a -s ("127.0.0.1:" + $p) shell getprop sys.boot_completed 2>&1) -join ''
    if ($st.Trim() -eq '1') { $d = "127.0.0.1:" + $p; break }
}
"live_device=" + $d
if ($d) {
    "http_proxy = [" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
    "route:"; (& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
    "model = " + ((& $a -s $d shell getprop ro.product.model) -join '')
}
