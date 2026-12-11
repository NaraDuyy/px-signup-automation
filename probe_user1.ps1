$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$cred = (Get-Content 'C:\px-signup\aw_creds.txt' -Raw).Trim()
$u = $cred.Split(':')[0]
(& $a -s $d shell input tap 640 524) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $u) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input swipe 640 620 640 260 450) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/r3x.png) | Out-Null
(& $a -s $d pull /sdcard/r3x.png 'C:\px-signup\r3x.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r3x.png').Length
