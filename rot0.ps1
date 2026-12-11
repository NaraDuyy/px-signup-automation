$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
"before_rot=" + (((& $adm -s $d shell settings get system user_rotation 2>&1) -join '').Trim())
"before_accel=" + (((& $adm -s $d shell settings get system accelerometer_rotation 2>&1) -join '').Trim())
& $adm -s $d shell settings put system accelerometer_rotation 1 2>&1 | Out-Null
& $adm -s $d shell settings put system user_rotation 0 2>&1 | Out-Null
Start-Sleep -Seconds 4
$disp = (& $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo|real |cur=' } | Select-Object -First 3)
"disp1=" + (($disp -join ' ; ').Trim())
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 40
& $adm -s $d shell screencap -p /sdcard/r0.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/r0.png 'C:\px-signup\shots\rot0_20.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\rot0_20.png')
"png=" + $img.Width + "x" + $img.Height
$img.Dispose()
"after_rot=" + (((& $adm -s $d shell settings get system user_rotation 2>&1) -join '').Trim())
