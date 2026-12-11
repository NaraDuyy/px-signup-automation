$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
function Cur { (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim() }
foreach ($sz in '720x1280', 'reset') {
    if ($sz -eq 'reset') { (& $adm -s $d shell wm size reset 2>&1) | Out-Null } else { (& $adm -s $d shell wm size $sz 2>&1) | Out-Null }
    (& $adm -s $d shell wm density 320 2>&1) | Out-Null
    Start-Sleep -Seconds 3
    "size=$sz base_cur=" + (Cur)
    foreach ($acc in 0, 1) {
        foreach ($rot in 0, 1, 2, 3) {
            (& $adm -s $d shell settings put system accelerometer_rotation $acc 2>&1) | Out-Null
            (& $adm -s $d shell settings put system user_rotation $rot 2>&1) | Out-Null
            Start-Sleep -Seconds 3
            "  accel=$acc rot=$rot -> " + (Cur)
        }
    }
}
