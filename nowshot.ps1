$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 20, 21) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\now_$i.png" 2>&1 | Out-Null
    if (Test-Path "C:\px-signup\shots\now_$i.png") {
        Add-Type -AssemblyName System.Drawing
        $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\now_$i.png")
        "idx$i png=$($img.Width)x$($img.Height)"
        $img.Dispose()
    }
    $d2 = ((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=|mRotation|init=' } | Select-Object -First 2)
    "   " + (($d2 -join ' ').Trim())
}
