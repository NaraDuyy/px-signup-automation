$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
(& $adm -s $d shell wm size reset 2>&1) | Out-Null
(& $adm -s $d shell wm density 320 2>&1) | Out-Null
(& $adm -s $d shell settings put system accelerometer_rotation 1 2>&1) | Out-Null
(& $adm -s $d shell settings put system user_rotation 0 2>&1) | Out-Null
(& $adm -s $d shell pm clear com.roblox.client 2>&1) | Out-Null
Start-Sleep -Seconds 4
"wm=" + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim()) + " / " + (((& $adm -s $d shell wm density 2>&1) -join ' ').Trim())
"disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 40
& $adm -s $d shell screencap -p /sdcard/p.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/p.png 'C:\px-signup\shots\nat1.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\nat1.png')
"png=$($img.Width)x$($img.Height)"
$img.Dispose()
