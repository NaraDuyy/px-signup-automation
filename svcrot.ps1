$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
"before: " + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
foreach ($n in 1, 0, 3) {
    $o = & $adm -s $d shell service call window 18 i32 $n 2>&1
    Start-Sleep -Seconds 4
    $cur = (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    $so = (((& $adm -s $d shell dumpsys input 2>&1) | Where-Object { $_ -match 'SurfaceOrientation' } | Select-Object -First 1) -join ' ').Trim()
    "n=$n out=" + (($o -join ' ').Trim()) + " | $cur | $so"
}
