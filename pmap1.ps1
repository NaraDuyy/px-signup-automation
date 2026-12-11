$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
(& $adm -s $d shell wm size 720x1280 2>&1) | Out-Null
(& $adm -s $d shell wm density 320 2>&1) | Out-Null
Start-Sleep -Seconds 4
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 40
& $adm -s $d shell screencap -p /sdcard/s1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/s1.png 'C:\px-signup\shots\ps1.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 932 2>&1 | Out-Null
Start-Sleep -Seconds 10
& $adm -s $d shell screencap -p /sdcard/s2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/s2.png 'C:\px-signup\shots\ps2.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
foreach ($f in 'ps1', 'ps2') {
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\$f.png")
    "$f=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
