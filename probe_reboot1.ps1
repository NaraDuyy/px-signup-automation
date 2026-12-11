$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
"--- quit ---"
(& $lc quit --name rb1) 2>&1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 6
"--- launch ---"
Start-Process -FilePath $lc -ArgumentList @('launch','--name','rb1') -WindowStyle Hidden
$ok = $false
for ($i = 1; $i -le 24; $i++) {
    Start-Sleep -Seconds 5
    & $a connect $d | Out-Null
    $e = (& $a -s $d shell echo ok 2>&1) -join ''
    if ($e.Trim() -eq 'ok') { "  booted after " + ($i*5) + "s"; $ok = $true; break }
}
"adb_ok=" + $ok
if ($ok) {
    "http_proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
    "boot=[" + ((& $a -s $d shell getprop sys.boot_completed) -join '') + "]"
    "model=[" + ((& $a -s $d shell getprop ro.product.model) -join '') + "]"
}
