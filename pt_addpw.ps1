$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/hw.png) | Out-Null
    (& $a -s $d pull /sdcard/hw.png ("C:\px-signup\shots\pw2_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\pw2_$n.png")).Length
}
Set-Content 'C:\px-signup\input_cmd.txt' '{"op":"click","idx":12,"gx":360,"gy":766}' -Encoding ASCII
(& schtasks /run /tn ldinput 2>&1) | Out-Null
Start-Sleep -Seconds 18
$s1 = Shot 'a_after'
$ok = ((& $a -s $d logcat -d -t 800 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
'after=' + $s1 + ' done_ok=' + [bool]$ok
