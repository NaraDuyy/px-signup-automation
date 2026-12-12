$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$ip = (& curl.exe -s --max-time 15 -x http://127.0.0.1:18081 https://api.ipify.org 2>$null) -join ''
& $L "relay18081_exit=$ip"
(& $a connect $d) | Out-Null
(& $a -s $d shell settings put global http_proxy '172.168.1.228:18081') | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell logcat -c) | Out-Null
(& $a -s $d shell input tap 360 877) | Out-Null
Start-Sleep -Seconds 20
(& $a -s $d shell screencap -p /sdcard/m1.png) | Out-Null
(& $a -s $d pull /sdcard/m1.png 'C:\px-signup\shots\step_m1.png') | Out-Null
& $L ('m1=' + (Get-Item 'C:\px-signup\shots\step_m1.png').Length)
$ok = ((& $a -s $d logcat -d -t 500 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
& $L ('done_ok=' + [bool]$ok)
(& $a -s $d shell logcat -d -t 2500) | Out-File 'C:\px-signup\pt_logcat3.txt' -Encoding UTF8
(Select-String -Path 'C:\px-signup\pt_logcat3.txt' -Pattern 'signup|SignUp|challenge|INIT_STATE|status:(4|5)|Connection refused' -CaseSensitive:$false | Select-Object -Last 12) | ForEach-Object { $_.Line.Trim().Substring(0, [Math]::Min(190, $_.Line.Trim().Length)) }
