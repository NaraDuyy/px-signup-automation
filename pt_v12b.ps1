$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell settings put system accelerometer_rotation 0 2>&1 | Out-Null
& $adm -s $d shell settings put system user_rotation 0 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash 2>&1 | Out-Null
Start-Sleep -Seconds 35
$dd = (& $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
'disp=' + [regex]::Match([string]$dd, 'app \d+ x \d+.*?rotation \d+').Value
& $adm -s $d shell screencap -p /sdcard/v2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/v2.png 'C:\px-signup\shots\v12b.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\v12b.png')
'png=' + $img.Width + 'x' + $img.Height + ' b=' + (Get-Item 'C:\px-signup\shots\v12b.png').Length
$img.Dispose()
