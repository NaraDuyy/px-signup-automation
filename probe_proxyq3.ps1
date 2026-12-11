$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
for ($i = 1; $i -le 4; $i++) {
    $c = (& $a connect $d 2>&1) -join ' '
    $boot = (& $a -s $d shell getprop sys.boot_completed 2>&1) -join ''
    $echo = (& $a -s $d shell echo ok 2>&1) -join ''
    "try$i connect=[$c] boot=[$boot] echo=[$echo]"
    if ($echo.Trim() -eq 'ok') { break }
    Start-Sleep -Seconds 3
}
"--- state ---"
"http_proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"host_http_proxy=[" + ((& $a -s $d shell settings get global global_http_proxy_host) -join '') + "]"
"model=[" + ((& $a -s $d shell getprop ro.product.model) -join '') + "]"
(& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
"--- app alive? ---"
(& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) | ForEach-Object { "  " + $_ }
