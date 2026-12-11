$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a connect $d | Out-Null
& $a -s $d shell am force-stop com.roblox.client | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.activity.StartupActivity 2>&1 | Select-Object -First 3 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 18
& $a -s $d shell screencap -p /sdcard/r1.png | Out-Null
& $a -s $d pull /sdcard/r1.png 'C:\px-signup\r1.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r1.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
"--- log tail ---"
(& $a -s $d logcat -d -t 30) | Select-String -Pattern 'Roblox|FATAL|UnsupportedDisplay' | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
