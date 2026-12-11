$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 20
$d = "127.0.0.1:" + (5555 + 2 * $i)
& $adm connect $d 2>&1 | Out-Null
foreach ($key in 'call.rotate', 'call.rotate') {
    $o = & $ld action --index $i --key $key 2>&1
    "action[$key]=" + (($o -join ' ').Trim())
    Start-Sleep -Seconds 4
    $dd = ((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1)
    "  " + (($dd -join ' ').Trim())
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\rot_$($key -replace '\.','_').png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $p = "C:\px-signup\shots\rot_$($key -replace '\.','_').png"
    if (Test-Path $p) {
        $img = [System.Drawing.Image]::FromFile($p)
        "  png=$($img.Width)x$($img.Height)"
        $img.Dispose()
    }
}
