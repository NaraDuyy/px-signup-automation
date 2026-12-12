$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/dq.png) | Out-Null
    (& $a -s $d pull /sdcard/dq.png ("C:\px-signup\shots\db_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\db_$n.png")).Length
}
(& $a connect $d) | Out-Null
for ($i = 0; $i -lt 16; $i++) { (& $a -s $d shell input swipe 561 950 561 730 100) | Out-Null; Start-Sleep -Milliseconds 900 }
Start-Sleep -Seconds 2
$s1 = Shot 'a_year'
(& $a -s $d shell input tap 192 984) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 392 984) | Out-Null
Start-Sleep -Seconds 2
$s2 = Shot 'b_md'
(& $a -s $d shell input tap 360 1073) | Out-Null
Start-Sleep -Seconds 4
$s3 = Shot 'c_form'
'year=' + $s1 + ' md=' + $s2 + ' form=' + $s3
