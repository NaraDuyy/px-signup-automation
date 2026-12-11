$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 32) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    "idx$i persist=" + (((& $adm -s $d shell getprop persist.sys.lcd_density 2>&1) -join '').Trim())
    "idx$i ro.sf=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "idx$i props_files=" + (((& $adm -s $d shell "ls /data/property | tr '\n' ' '" 2>&1) -join ' ').Trim())
}
$d = '127.0.0.1:5619'
& $adm -s $d shell setprop persist.sys.lcd_density 320 2>&1 | ForEach-Object { "setprop=$_" }
Start-Sleep -Seconds 2
"after_persist=" + (((& $adm -s $d shell getprop persist.sys.lcd_density 2>&1) -join '').Trim())
"after_ro_sf=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
