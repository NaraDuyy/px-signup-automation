$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
foreach ($n in 4..10) {
    & $ld modify --index $n --cpu 2 --memory 2048 --resolution 720,1280,320 | Out-Null
    & $ld rename --index $n --title "rb$n" | Out-Null
    "rb$n mod_rc=$LASTEXITCODE"
}
& $ld list2
