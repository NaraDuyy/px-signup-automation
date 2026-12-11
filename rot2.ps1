$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
(& $adm -s $d shell settings put system accelerometer_rotation 0 2>&1) | Out-Null
(& $adm -s $d shell settings put system user_rotation 1 2>&1) | Out-Null
foreach ($w in 1, 5, 10, 15) {
    Start-Sleep -Seconds $w
    $cur = (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    $surf = (((& $adm -s $d shell dumpsys input 2>&1) | Where-Object { $_ -match 'SurfaceOrientation' } | Select-Object -First 1) -join ' ').Trim()
    "t+$w cur=$cur | $surf"
}
& $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\ct1c.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\ct1c.png')
"png=$($img.Width)x$($img.Height)"
$img.Dispose()
