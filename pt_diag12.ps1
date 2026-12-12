$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/ht.png) | Out-Null
    (& $a -s $d pull /sdcard/ht.png ("C:\px-signup\shots\pt_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\pt_$n.png")).Length
}
# 1) adb tap on the button
(& $a connect $d) | Out-Null
(& $a -s $d shell input tap 360 766) | Out-Null
Start-Sleep -Seconds 5
$s1 = Shot 'a_adbtap'
# 2) real click on the eye icon (mapping check, harmless)
Set-Content 'C:\px-signup\input_cmd.txt' '{"op":"click","idx":12,"gx":631,"gy":484}' -Encoding ASCII
(& schtasks /run /tn ldinput 2>&1) | Out-Null
Start-Sleep -Seconds 6
$s2 = Shot 'b_eye'
'adbtap=' + $s1 + ' eye=' + $s2
