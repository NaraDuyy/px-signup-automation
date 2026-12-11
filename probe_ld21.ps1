$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
& "$ld\adb.exe" kill-server 2>&1 | Out-Null
Start-Sleep -Seconds 2
foreach ($p in 5557,5559) {
    "connect $p :"
    & "$ld\adb.exe" connect ("127.0.0.1:" + $p) 2>&1 | ForEach-Object { "  " + $_ }
}
"--- devices ---"
& "$ld\adb.exe" devices 2>&1 | ForEach-Object { "  " + $_ }
"--- props ---"
foreach ($p in 5557,5559) {
    $sn = "127.0.0.1:$p"
    $b = & "$ld\adb.exe" -s $sn shell getprop sys.boot_completed 2>&1
    $r = & "$ld\adb.exe" -s $sn shell getprop ro.build.version.release 2>&1
    $m = & "$ld\adb.exe" -s $sn shell getprop ro.product.model 2>&1
    $a = & "$ld\adb.exe" -s $sn shell getprop ro.product.cpu.abi 2>&1
    "  $sn boot=" + ($b -join '') + " rel=" + ($r -join '') + " model=" + ($m -join '') + " abi=" + ($a -join '')
}
