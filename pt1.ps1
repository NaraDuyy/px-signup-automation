$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
& $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 45
& $adm -s $d shell screencap -p /sdcard/p1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/p1.png 'C:\px-signup\shots\pt1.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 932 2>&1 | Out-Null
Start-Sleep -Seconds 8
& $adm -s $d shell screencap -p /sdcard/p2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/p2.png 'C:\px-signup\shots\pt2.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
foreach ($f in 'pt1', 'pt2') {
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\$f.png")
    "$f=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
