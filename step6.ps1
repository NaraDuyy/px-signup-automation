$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 950 212) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/s6.png) | Out-Null
(& $a -s $d pull /sdcard/s6.png C:\px-signup\shots\s6.png) 2>&1 | Out-Null
$p = (& $a -s $d shell dumpsys window) | Select-String 'mCurrentFocus'
"focus=" + ($p -join ' ')
"shot6=" + (Test-Path 'C:\px-signup\shots\s6.png')
