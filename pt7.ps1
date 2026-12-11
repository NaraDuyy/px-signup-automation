$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input tap 185 984 2>&1 | Out-Null
Start-Sleep -Milliseconds 1200
& $adm -s $d shell input tap 396 984 2>&1 | Out-Null
Start-Sleep -Milliseconds 1500
& $adm -s $d shell screencap -p /sdcard/f3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/f3.png 'C:\px-signup\shots\pf3.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 1136 2>&1 | Out-Null
Start-Sleep -Seconds 5
& $adm -s $d shell screencap -p /sdcard/f4.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/f4.png 'C:\px-signup\shots\pf4.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
foreach ($f in 'pf3', 'pf4') { $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\$f.png"); "$f b=$((Get-Item "C:\px-signup\shots\$f.png").Length)"; $img.Dispose() }
