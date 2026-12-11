$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a connect $d | Out-Null
& $a -s $d shell screencap -p /sdcard/r16.png | Out-Null
& $a -s $d pull /sdcard/r16.png 'C:\px-signup\r16.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r16.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
"--- last signup responses ---"
(& $a -s $d logcat -d -t 600) | Select-String -Pattern 'auth.roblox.com/v2/signup|challenge-dialog|users.roblox.com/v1/users' | Select-Object -Last 6 | ForEach-Object { "  " + $_.Line }
