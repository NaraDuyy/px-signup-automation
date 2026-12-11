$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell input tap 640 660) | Out-Null
Start-Sleep -Seconds 6
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/h1.png) | Out-Null
(& $a -s $d pull /sdcard/h1.png 'C:\px-signup\h1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\h1.png').Length
"--- logcat ---"
(& $a -s $d logcat -d -t 150) | Select-String -Pattern 'Upgrade|upgrade|version' | Select-Object -Last 5 | ForEach-Object { "  " + $_.Line.Substring(0,[Math]::Min(160,$_.Line.Length)) }
