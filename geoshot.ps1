$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    & $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
    Start-Sleep -Seconds 2
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
}
Start-Sleep -Seconds 30
foreach ($i in 2, 20) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    $f = "C:\px-signup\shots\geo_$i.png"
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png $f 2>&1 | Out-Null
    if (Test-Path $f) {
        Add-Type -AssemblyName System.Drawing
        $img = [System.Drawing.Image]::FromFile($f)
        "idx$i png=$($img.Width)x$($img.Height) bytes=$((Get-Item $f).Length)"
        $img.Dispose()
    } else { "idx$i no_png" }
}
