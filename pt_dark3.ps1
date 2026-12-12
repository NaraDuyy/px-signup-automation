$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/dw.png) | Out-Null
    (& $a -s $d pull /sdcard/dw.png ("C:\px-signup\shots\dc_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\dc_$n.png")).Length
}
(& $a connect $d) | Out-Null
(& $a -s $d shell input tap 192 940) | Out-Null
Start-Sleep -Milliseconds 1800
(& $a -s $d shell input tap 392 940) | Out-Null
Start-Sleep -Milliseconds 1800
$s1 = Shot 'a_set'
(& $a -s $d shell input tap 360 1073) | Out-Null
Start-Sleep -Seconds 4
$s2 = Shot 'b_form'
'au=' + $s1 + ' form=' + $s2
