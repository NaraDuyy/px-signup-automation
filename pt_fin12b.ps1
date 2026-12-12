$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$U = 'ldzhold7701'
$pw = 'Dk' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'zq'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/hz.png) | Out-Null
    (& $a -s $d pull /sdcard/hz.png ("C:\px-signup\shots\pz_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\pz_$n.png")).Length
}
(& $a connect $d) | Out-Null
(& $a -s $d shell input tap 360 484) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $pw) | Out-Null
Start-Sleep -Seconds 2
$s1 = Shot 'a_typed'
Set-Content 'C:\px-signup\input_cmd.txt' '{"op":"click","idx":12,"gx":360,"gy":766}' -Encoding ASCII
(& schtasks /run /tn ldinput 2>&1) | Out-Null
Start-Sleep -Seconds 15
$s2 = Shot 'b_done'
Add-Content 'C:\px-signup\ld_accounts_dark.txt' ($U + ' ' + $pw) -Encoding ASCII
'typed=' + $s1 + ' done=' + $s2 + ' pwlen=' + $pw.Length
