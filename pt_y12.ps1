$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell settings put --user 0 system accelerometer_rotation 0 2>&1 | Out-Null
& $adm -s $d shell settings put --user 0 system user_rotation 1 2>&1 | Out-Null
Start-Sleep -Seconds 2
'acc=' + (((& $adm -s $d shell settings get system accelerometer_rotation 2>&1) -join '').Trim())
'usr=' + (((& $adm -s $d shell settings get system user_rotation 2>&1) -join '').Trim())
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash 2>&1 | Out-Null
Start-Sleep -Seconds 30
$dd = (& $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
'disp=' + [regex]::Match([string]$dd, 'app \d+ x \d+.*?rotation \d+').Value
'wms=' + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
& $adm -s $d shell screencap -p /sdcard/y1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y1.png 'C:\px-signup\shots\y12.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\y12.png')
'png=' + $img.Width + 'x' + $img.Height
$img.Dispose()
