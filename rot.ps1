$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    $rot = ((& $adm -s $d shell settings get system user_rotation 2>&1) -join '').Trim()
    $acc = ((& $adm -s $d shell settings get system accelerometer_rotation 2>&1) -join '').Trim()
    $top = ((& $adm -s $d shell dumpsys activity activities 2>&1) | Where-Object { $_ -match 'mResumedActivity|topResumedActivity' } | Select-Object -First 1)
    $disp = ((& $adm -s $d shell dumpsys display 2>&1) | Where-Object { $_ -match 'mCurrentOrientation|rotation=' } | Select-Object -First 2)
    "idx$i user_rotation=$rot accel=$acc"
    "   top=" + (($top -join ' ').Trim())
    "   disp=" + (($disp -join ' | ').Trim())
}
