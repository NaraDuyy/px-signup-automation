$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
(& $a connect $d) | Out-Null
(& $a -s $d shell input swipe 360 302 360 302 8000) | Out-Null
Start-Sleep -Seconds 6
(& $a -s $d shell screencap -p /sdcard/p1.png) | Out-Null
(& $a -s $d pull /sdcard/p1.png 'C:\px-signup\shots\step_p1.png') | Out-Null
& $L ('hold8s=' + (Get-Item 'C:\px-signup\shots\step_p1.png').Length)
Start-Sleep -Seconds 4
(& $a -s $d shell screencap -p /sdcard/p2.png) | Out-Null
(& $a -s $d pull /sdcard/p2.png 'C:\px-signup\shots\step_p2.png') | Out-Null
& $L ('hold8s_after=' + (Get-Item 'C:\px-signup\shots\step_p2.png').Length)
'p1=' + (Get-Item 'C:\px-signup\shots\step_p1.png').Length
'p2=' + (Get-Item 'C:\px-signup\shots\step_p2.png').Length
