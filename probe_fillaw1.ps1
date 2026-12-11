$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$u = 'awz' + (-join ((48..57) | Get-Random -Count 7 | ForEach-Object { [char]$_ }))
$p = 'Pt' + (-join ((48..57) | Get-Random -Count 9 | ForEach-Object { [char]$_ })) + '!a'
Set-Content -Path 'C:\px-signup\aw_creds.txt' -Value ($u + ':' + $p) -Encoding ASCII
"username=$u"
(& $a -s $d shell input tap 640 524) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $u) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input swipe 640 600 640 250 400) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/m1.png) | Out-Null
(& $a -s $d pull /sdcard/m1.png 'C:\px-signup\m1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\m1.png').Length
