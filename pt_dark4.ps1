param([string]$U = 'ldzdark8801')
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/dz.png) | Out-Null
    (& $a -s $d pull /sdcard/dz.png ("C:\px-signup\shots\dd_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\dd_$n.png")).Length
}
(& $a connect $d) | Out-Null
(& $a -s $d shell input tap 360 523) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
$s1 = Shot 'a_user'
(& $a -s $d shell logcat -c) | Out-Null
(& $a -s $d shell input tap 360 877) | Out-Null
Start-Sleep -Seconds 18
$s2 = Shot 'b_after'
$ok = ((& $a -s $d logcat -d -t 600 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
'user=' + $s1 + ' after=' + $s2 + ' done_ok=' + [bool]$ok
