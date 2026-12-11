$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    "--- idx$i props ---"
    ((& $adm -s $d shell getprop 2>&1) | Where-Object { $_ -match 'display|screen|lcd|dpi|density|resolution|panel' }) -join "`n"
}
