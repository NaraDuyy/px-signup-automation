$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell settings put system accelerometer_rotation 0 2>&1 | Out-Null
& $adm -s $d shell settings put system user_rotation 0 2>&1 | Out-Null
Start-Sleep -Seconds 5
$o = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
$m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+)')
"disp app=$($m.Groups[1].Value)x$($m.Groups[2].Value) rot=$($m.Groups[3].Value)"
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 45
& $adm -s $d shell screencap -p /sdcard/h.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/h.png 'C:\px-signup\shots\h32.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\h32.png')
"png=" + $img.Width + "x" + $img.Height
$img.Dispose()
$o2 = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
$m2 = [regex]::Match([string]$o2, 'app (\d+) x (\d+).*rotation (\d+)')
"disp2 app=$($m2.Groups[1].Value)x$($m2.Groups[2].Value) rot=$($m2.Groups[3].Value)"
