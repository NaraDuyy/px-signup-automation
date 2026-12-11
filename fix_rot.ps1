$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
(& $a -s $d shell settings put system accelerometer_rotation 1) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell settings put system user_rotation 1) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell settings put system user_rotation 0) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell settings put system accelerometer_rotation 0) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell wm size reset) | Out-Null
(& $a -s $d shell wm density reset) | Out-Null
Start-Sleep -Seconds 2
$line = (& $a -s $d shell dumpsys display | Select-String 'mOverrideDisplayInfo' | Select-Object -First 1).ToString()
if ($line -match 'app (\d+) x (\d+).*rotation (\d)') { "override_app=$($Matches[1])x$($Matches[2]) rot=$($Matches[3])" } else { "override_line=" + $line.Substring(0, [Math]::Min(120, $line.Length)) }
(& $a -s $d shell screencap -p /sdcard/rot.png) | Out-Null
(& $a -s $d pull /sdcard/rot.png C:\px-signup\shots\rot.png) 2>&1 | Out-Null
"shot=" + (Test-Path 'C:\px-signup\shots\rot.png')
