$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
& $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 40
& $adm -s $d shell input tap 360 1024 2>&1 | Out-Null
Start-Sleep -Seconds 8
for ($i = 1; $i -le 10; $i++) {
    & $adm -s $d shell input swipe 563 1000 563 780 100 2>&1 | Out-Null
    Start-Sleep -Milliseconds 900
}
Start-Sleep -Seconds 2
& $adm -s $d shell screencap -p /sdcard/f1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/f1.png 'C:\px-signup\shots\pf1.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 1136 2>&1 | Out-Null
Start-Sleep -Seconds 5
& $adm -s $d shell screencap -p /sdcard/f2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/f2.png 'C:\px-signup\shots\pf2.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
foreach ($f in 'pf1', 'pf2') { $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\$f.png"); "$f=$($img.Width)x$($img.Height) b=$((Get-Item "C:\px-signup\shots\$f.png").Length)"; $img.Dispose() }
