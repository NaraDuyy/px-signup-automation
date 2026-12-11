$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 3, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    $l = ((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1)
    "idx$i " + (($l -join ' ').Trim())
    $sec = ((& $adm -s $d shell settings list system 2>&1) | Where-Object { $_ -match 'rotation|orientation' })
    "   sys: " + (($sec -join ' ; ').Trim())
}
