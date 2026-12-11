$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
$u = 'dq' + (-join ((48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ }))
$p = 'Zx' + (-join ((48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + '!q'
"user=$u"
"pass_len=" + $p.Length
Set-Content -Path 'C:\px-signup\newcreds.txt' -Value ($u + ':' + $p) -Encoding ASCII
& $a -s $d shell input tap 360 1117 | Out-Null
Start-Sleep -Seconds 3
& $a -s $d shell screencap -p /sdcard/r9a.png | Out-Null
& $a -s $d pull /sdcard/r9a.png 'C:\px-signup\r9a.png' | Out-Null
& $a -s $d shell input tap 360 392 | Out-Null
Start-Sleep -Seconds 1
& $a -s $d shell input text $u | Out-Null
Start-Sleep -Seconds 1
& $a -s $d shell input keyevent 4 | Out-Null
Start-Sleep -Seconds 1
& $a -s $d shell input tap 360 511 | Out-Null
Start-Sleep -Seconds 1
& $a -s $d shell input text $p | Out-Null
Start-Sleep -Seconds 1
& $a -s $d shell input keyevent 4 | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell screencap -p /sdcard/r9.png | Out-Null
& $a -s $d pull /sdcard/r9.png 'C:\px-signup\r9.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r9.png').Length
