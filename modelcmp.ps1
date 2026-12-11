$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 3, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    $m = ((& $adm -s $d shell getprop ro.product.model 2>&1) -join '').Trim()
    $mf = ((& $adm -s $d shell getprop ro.product.manufacturer 2>&1) -join '').Trim()
    $dev = ((& $adm -s $d shell getprop ro.product.device 2>&1) -join '').Trim()
    $br = ((& $adm -s $d shell getprop ro.product.brand 2>&1) -join '').Trim()
    $dpi = ((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim()
    "idx$i model=$m mf=$mf dev=$dev brand=$br dpi=$dpi"
}
