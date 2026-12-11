$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input tap 360 1021 | Out-Null
Start-Sleep -Seconds 5
& $a -s $d shell screencap -p /sdcard/r3.png | Out-Null
& $a -s $d pull /sdcard/r3.png 'C:\px-signup\r3.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r3.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
"size=" + ((& $a -s $d shell wm size) -join '')
(& $a -s $d logcat -d -t 40) | Select-String -Pattern 'Roblox|signup|SignUp|challenge|FATAL' | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
