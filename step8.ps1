$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input tap 370 212) | Out-Null
Start-Sleep -Seconds 3
$ime = (& $a -s $d shell dumpsys input_method) | Select-String 'mInputShown|mIsInputViewShown'
"ime=" + ($ime -join ' ')
(& $a -s $d shell input text '01') | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/b1.png) | Out-Null
(& $a -s $d pull /sdcard/b1.png C:\px-signup\shots\b1.png) 2>&1 | Out-Null
"b1=" + (Test-Path 'C:\px-signup\shots\b1.png')
