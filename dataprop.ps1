$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    "--- idx$i /data/property ---"
    ((& $adm -s $d shell ls /data/property 2>&1) | Where-Object { $_ -match 'density|display|dpi|size|lcd' }) -join "`n"
    "--- idx$i verbose display props ---"
    ((& $adm -s $d shell getprop persist.sys.lcd_density 2>&1) -join '').Trim()
    ((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim()
    & $adm -s $d shell cat /data/property/persist.sys.display.size 2>&1 | Out-Null
}
