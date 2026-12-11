$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $a kill-server | Out-Null
Start-Sleep -Seconds 2
foreach ($p in 5559, 5563, 5565, 5567) {
    $r = (& $a connect "127.0.0.1:$p") -join ' '
    "connect $p -> $r"
}
& $a devices
