$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 25
& $adm -s $d shell screencap -p /sdcard/a.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/a.png 'C:\px-signup\shots\w0.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 932 2>&1 | Out-Null
Start-Sleep -Seconds 12
& $adm -s $d shell screencap -p /sdcard/b.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/b.png 'C:\px-signup\shots\w1.png' 2>&1 | Out-Null
"disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
Add-Type -AssemblyName System.Drawing
foreach ($f in 'w0', 'w1') {
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\$f.png")
    "$f=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
