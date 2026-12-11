$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
(& $adm -s $d shell wm size 720x1280 2>&1) | Out-Null
(& $adm -s $d shell wm density 320 2>&1) | Out-Null
(& $adm -s $d shell settings put system accelerometer_rotation 0 2>&1) | Out-Null
(& $adm -s $d shell settings put system user_rotation 1 2>&1) | Out-Null
Start-Sleep -Seconds 6
"size=" + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
"rot=" + (((& $adm -s $d shell settings get system user_rotation 2>&1) -join '').Trim())
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 30
& $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\geo20d.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\geo20d.png')
"png=$($img.Width)x$($img.Height)"
$img.Dispose()
