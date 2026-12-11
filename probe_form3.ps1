$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$cred = (Get-Content 'C:\px-signup\aw_creds.txt' -Raw).Trim()
$u = $cred.Split(':')[0]; $p = $cred.Split(':')[1]
"--- wheel to 2000 ---"
for ($i = 1; $i -le 10; $i++) { (& $a -s $d shell input swipe 960 150 960 550 400) | Out-Null; Start-Sleep -Milliseconds 700 }
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/r1x.png) | Out-Null
(& $a -s $d pull /sdcard/r1x.png 'C:\px-signup\r1x.png') | Out-Null
"wheel_shot=" + (Get-Item 'C:\px-signup\r1x.png').Length
"--- confirm birthday ---"
(& $a -s $d shell input tap 640 509) | Out-Null
Start-Sleep -Seconds 5
(& $a -s $d shell screencap -p /sdcard/r2x.png) | Out-Null
(& $a -s $d pull /sdcard/r2x.png 'C:\px-signup\r2x.png') | Out-Null
"form_shot=" + (Get-Item 'C:\px-signup\r2x.png').Length
