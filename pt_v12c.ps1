$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
& $adm -s $d reboot 2>&1 | Out-Null
Start-Sleep -Seconds 75
& $adm connect $d 2>&1 | Out-Null
'boot=' + (((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim())
$dd = (& $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
'disp=' + [regex]::Match([string]$dd, 'app \d+ x \d+.*?rotation \d+').Value
'wms=' + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
& $adm -s $d shell screencap -p /sdcard/v3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/v3.png 'C:\px-signup\shots\v12c.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\v12c.png')
'png=' + $img.Width + 'x' + $img.Height
$img.Dispose()
