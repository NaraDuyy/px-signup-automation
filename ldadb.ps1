$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
foreach ($n in 4..7) {
    $r = (& $ld adb --index $n --command "getprop sys.boot_completed") -join ' '
    "idx$n boot=[$r]"
}
