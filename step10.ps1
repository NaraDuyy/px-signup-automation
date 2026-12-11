$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell logcat -d -t 3000) | Out-File -Encoding utf8 C:\px-signup\lc2.txt
$pats = 'chromium', 'net::', 'ERR_', 'challenge', 'csrf', '403', 'signup', 'SignUp'
$hits = Select-String -Path C:\px-signup\lc2.txt -Pattern $pats -SimpleMatch | Select-Object -Last 15
foreach ($h in $hits) { $h.Line }
"---- waiting for wheel settle ----"
Start-Sleep -Seconds 12
(& $a -s $d shell screencap -p /sdcard/d1.png) | Out-Null
(& $a -s $d pull /sdcard/d1.png C:\px-signup\shots\d1.png) 2>&1 | Out-Null
"d1=" + (Test-Path 'C:\px-signup\shots\d1.png')
