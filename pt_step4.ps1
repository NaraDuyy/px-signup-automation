$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
'--- logcat2 http/signup lines ---'
if (Test-Path 'C:\px-signup\pt_logcat2.txt') {
    (Select-String -Path 'C:\px-signup\pt_logcat2.txt' -Pattern 'signup|SignUp|create|Http|challenge|INIT_STATE' -CaseSensitive:$false | Select-Object -Last 15) | ForEach-Object { $_.Line.Trim().Substring(0, [Math]::Min(190, $_.Line.Trim().Length)) }
} else { 'no logcat2' }
(& $a connect $d) | Out-Null
(& $a -s $d shell input tap 360 877) | Out-Null
Start-Sleep -Seconds 12
(& $a -s $d shell screencap -p /sdcard/k1.png) | Out-Null
(& $a -s $d pull /sdcard/k1.png 'C:\px-signup\shots\step_k1.png') | Out-Null
& $L ('k1=' + (Get-Item 'C:\px-signup\shots\step_k1.png').Length)
& $a -s $d shell input tap 360 890 2>&1 | Out-Null
Start-Sleep -Seconds 12
(& $a -s $d shell screencap -p /sdcard/k2.png) | Out-Null
(& $a -s $d pull /sdcard/k2.png 'C:\px-signup\shots\step_k2.png') | Out-Null
& $L ('k2=' + (Get-Item 'C:\px-signup\shots\step_k2.png').Length)
'k1=' + (Get-Item 'C:\px-signup\shots\step_k1.png').Length
'k2=' + (Get-Item 'C:\px-signup\shots\step_k2.png').Length
