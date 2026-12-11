$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 50
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/j1.png) | Out-Null
(& $a -s $d pull /sdcard/j1.png 'C:\px-signup\j1.png') | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\j1.png'); "shot=" + $img.Width + "x" + $img.Height + " " + (Get-Item 'C:\px-signup\j1.png').Length; $img.Dispose()
