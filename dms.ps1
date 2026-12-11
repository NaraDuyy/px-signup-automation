$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    "--- idx$i display-manager-state.xml ---"
    ((& $adm -s $d shell cat /data/system/display-manager-state.xml 2>&1) -join "`n")
}
