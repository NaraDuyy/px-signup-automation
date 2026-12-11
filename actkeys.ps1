$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 30
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
function Cur { (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim() }
"start: " + (Cur)
foreach ($k in 'call.rotate', 'rotate', 'call.rotateScreen', 'call_rotate', 'rotation') {
    $o = & $ld action --index $i --key $k 2>&1
    $flat = (($o -join ' ').Trim())
    $isHelp = $flat -match 'Usage|usage|unknown|help'
    "key=$k out=" + $flat.Substring(0, [Math]::Min(60, $flat.Length)) + " help=$isHelp"
    if (-not $isHelp) { Start-Sleep -Seconds 4; "   after: " + (Cur) }
}
