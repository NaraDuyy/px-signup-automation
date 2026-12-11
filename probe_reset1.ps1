$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- reset display override ---"
(& $a -s $d shell wm size reset) | ForEach-Object { "  " + $_ }
(& $a -s $d shell wm density reset) | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 4
"wm_size=[" + ((& $a -s $d shell wm size) -join '') + "]"
"wm_density=[" + ((& $a -s $d shell wm density) -join '') + "]"
"--- relaunch app ---"
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
(& $a -s $d shell am force-stop com.heo.heoswap) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 40
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/g1.png) | Out-Null
(& $a -s $d pull /sdcard/g1.png 'C:\px-signup\g1.png') | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\g1.png'); "shot_g1=" + $img.Width + "x" + $img.Height; $img.Dispose()
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 3 | ForEach-Object { "  " + $_ }
