$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Select-Object -Last 2 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 22
& $a -s $d shell screencap -p /sdcard/r2.png | Out-Null
& $a -s $d pull /sdcard/r2.png 'C:\px-signup\r2.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r2.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d logcat -d -t 60) | Select-String -Pattern 'Roblox|FATAL|DisplaySize|Exception' | Select-Object -First 6 | ForEach-Object { "  " + $_.Line }
