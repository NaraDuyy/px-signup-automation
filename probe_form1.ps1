$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 640 426) | Out-Null
Start-Sleep -Seconds 6
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/k1.png) | Out-Null
(& $a -s $d pull /sdcard/k1.png 'C:\px-signup\k1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\k1.png').Length
