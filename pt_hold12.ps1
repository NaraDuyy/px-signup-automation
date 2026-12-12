$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
(& $a connect $d) | Out-Null
(& $a -s $d shell input swipe 360 302 363 305 12000) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/r1.png) | Out-Null
(& $a -s $d pull /sdcard/r1.png 'C:\px-signup\shots\hold12_a.png') | Out-Null
& $L ('hold12_a=' + (Get-Item 'C:\px-signup\shots\hold12_a.png').Length)
Start-Sleep -Seconds 8
(& $a -s $d shell screencap -p /sdcard/r2.png) | Out-Null
(& $a -s $d pull /sdcard/r2.png 'C:\px-signup\shots\hold12_b.png') | Out-Null
& $L ('hold12_b=' + (Get-Item 'C:\px-signup\shots\hold12_b.png').Length)
$ok = ((& $a -s $d logcat -d -t 600 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
& $L ('done_ok=' + [bool]$ok)
'half_a=' + (Get-Item 'C:\px-signup\shots\hold12_a.png').Length + ' half_b=' + (Get-Item 'C:\px-signup\shots\hold12_b.png').Length + ' done_ok=' + [bool]$ok
