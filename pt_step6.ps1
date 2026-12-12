$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
(& $a connect $d) | Out-Null
(& $a -s $d shell logcat -c) | Out-Null
(& $a -s $d shell input tap 360 877) | Out-Null
Start-Sleep -Seconds 18
(& $a -s $d shell screencap -p /sdcard/n1.png) | Out-Null
(& $a -s $d pull /sdcard/n1.png 'C:\px-signup\shots\step_n1.png') | Out-Null
& $L ('n1=' + (Get-Item 'C:\px-signup\shots\step_n1.png').Length)
$ok = ((& $a -s $d logcat -d -t 600 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
& $L ('done_ok=' + [bool]$ok)
(& $a -s $d shell logcat -d -t 3000) | Out-File 'C:\px-signup\pt_logcat4.txt' -Encoding UTF8
(Select-String -Path 'C:\px-signup\pt_logcat4.txt' -Pattern 'signup|SignUp|challenge|INIT_STATE|status:(4|5)|refused|Error' -CaseSensitive:$false | Select-Object -Last 14) | ForEach-Object { $_.Line.Trim().Substring(0, [Math]::Min(200, $_.Line.Trim().Length)) }
