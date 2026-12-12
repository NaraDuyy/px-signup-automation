$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
(& $a connect $d) | Out-Null
for ($i = 1; $i -le 5; $i++) {
    Start-Sleep -Seconds 12
    (& $a -s $d shell screencap -p /sdcard/o.png) | Out-Null
    (& $a -s $d pull /sdcard/o.png "C:\px-signup\shots\step_o$i.png") | Out-Null
    $sz = (Get-Item "C:\px-signup\shots\step_o$i.png").Length
    & $L "o$i=$sz"
}
$ok = ((& $a -s $d logcat -d -t 800 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
& $L ('done_ok=' + [bool]$ok)
'last_sz=' + $sz
'done_ok=' + [bool]$ok
