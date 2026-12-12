$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25)
foreach ($i in $slots) {
    $dev = '127.0.0.1:' + (5555 + (2 * $i))
    & $adm connect $dev 2>&1 | Out-Null
    & $adm -s $dev shell wm size reset 2>&1 | Out-Null
}
Start-Sleep -Seconds 5
$out = @()
foreach ($i in $slots) {
    $dev = '127.0.0.1:' + (5555 + (2 * $i))
    $wms = ((& $adm -s $dev shell wm size 2>&1) -join ' ').Trim()
    $out += ('idx=' + $i + ' ' + $wms)
}
Set-Content 'C:\px-signup\fleet_reset.txt' -Value ($out -join "`r`n") -Encoding ASCII
$out
