$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$cred = (Get-Content 'C:\px-signup\aw_creds.txt' -Raw).Trim()
$u = $cred.Split(':')[0]; $p = $cred.Split(':')[1]
"user=$u pass_len=" + $p.Length
"relay_before=" + ((Get-Content 'C:\px-signup\relay.log').Count)
(& $a -s $d shell input tap 640 426) | Out-Null
Start-Sleep -Seconds 5
"--- birthday 2000 ---"
for ($i = 1; $i -le 10; $i++) { (& $a -s $d shell input swipe 960 150 960 550 400) | Out-Null; Start-Sleep -Milliseconds 650 }
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 640 509) | Out-Null
Start-Sleep -Seconds 4
"--- username ---"
(& $a -s $d shell input tap 640 524) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $u) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
"--- password ---"
(& $a -s $d shell input tap 640 600) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $p) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input swipe 640 620 640 300 400) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/q9.png) | Out-Null
(& $a -s $d pull /sdcard/q9.png 'C:\px-signup\q9.png') | Out-Null
"pre_submit_shot=" + (Get-Item 'C:\px-signup\q9.png').Length
"--- submit ---"
(& $a -s $d shell input tap 640 401) | Out-Null
Start-Sleep -Seconds 18
(& $a -s $d shell screencap -p /sdcard/q10.png) | Out-Null
(& $a -s $d pull /sdcard/q10.png 'C:\px-signup\q10.png') | Out-Null
"post_submit_shot=" + (Get-Item 'C:\px-signup\q10.png').Length
"--- logcat ---"
(& $a -s $d logcat -d -t 300) | Select-String -Pattern 'HttpResponse.*signup|ChallengeHybrid|onReceivedError|challenge' | Select-Object -Last 6 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(190, $_.Line.Length)) }
"--- relay ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 6 | ForEach-Object { "  " + $_ }
