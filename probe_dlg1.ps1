$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- tap UPGRADE ---"
(& $a -s $d shell input tap 885 495) | Out-Null
Start-Sleep -Seconds 6
(& $a -s $d shell screencap -p /sdcard/h2.png) | Out-Null
(& $a -s $d pull /sdcard/h2.png 'C:\px-signup\h2.png') | Out-Null
"after_upgrade_shot=" + (Get-Item 'C:\px-signup\h2.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
"--- tap scrim (outside dialog) ---"
(& $a -s $d shell input tap 80 120) | Out-Null
Start-Sleep -Seconds 4
(& $a -s $d shell screencap -p /sdcard/h3.png) | Out-Null
(& $a -s $d pull /sdcard/h3.png 'C:\px-signup\h3.png') | Out-Null
"after_scrim_shot=" + (Get-Item 'C:\px-signup\h3.png').Length
"--- activities ---"
(& $a -s $d shell dumpsys activity activities | Select-String 'mResumedActivity|topResumedActivity') | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
