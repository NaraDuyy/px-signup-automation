$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
foreach ($n in 4..10) {
    & $ld rename --index $n --title "rb$n" | Out-Null
}
& $ld list2
