$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$cred = (Get-Content 'C:\px-signup\aw_creds.txt' -Raw).Trim()
$p = $cred.Split(':')[1]
(& $a -s $d shell input tap 640 371) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $p) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/r6x.png) | Out-Null
(& $a -s $d pull /sdcard/r6x.png 'C:\px-signup\r6x.png') | Out-Null
"pre_shot=" + (Get-Item 'C:\px-signup\r6x.png').Length
(& $a -s $d shell input tap 640 653) | Out-Null
Start-Sleep -Seconds 12
(& $a -s $d shell screencap -p /sdcard/r7x.png) | Out-Null
(& $a -s $d pull /sdcard/r7x.png 'C:\px-signup\r7x.png') | Out-Null
"post_shot=" + (Get-Item 'C:\px-signup\r7x.png').Length
(& $a -s $d logcat -d -t 400) | Select-String -Pattern 'signup|SignUp|password|Password|DONE' | Select-Object -Last 5 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(170, $_.Line.Length)) }
