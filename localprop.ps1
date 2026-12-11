$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 3, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    "--- idx$i local.prop ---"
    ((& $adm -s $d shell cat /data/local.prop 2>&1) -join "`n").Trim()
    "--- idx$i /data/system/display_settings? ---"
    ((& $adm -s $d shell "ls /data/system 2>/dev/null | grep -i -E 'display|overlay'" 2>&1) -join "`n").Trim()
}
