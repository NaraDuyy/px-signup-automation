$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 3, 12, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    $b = ((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()
    if ($b -ne '1') { "idx$i not running"; continue }
    $p = (& $adm -s $d shell "dumpsys package com.roblox.client | grep -E 'versionName|versionCode|lastUpdateTime|firstInstallTime'" 2>&1) -join ' | '
    "idx$i : " + ($p -replace '\s+', ' ').Trim()
}
