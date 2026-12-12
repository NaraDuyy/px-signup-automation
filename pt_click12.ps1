$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/hy.png) | Out-Null
    (& $a -s $d pull /sdcard/hy.png ("C:\px-signup\shots\py_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\py_$n.png")).Length
}
Set-Content 'C:\px-signup\input_cmd.txt' '{"op":"click","idx":12,"gx":360,"gy":877}' -Encoding ASCII
Remove-Item 'C:\px-signup\input_res.txt' -ErrorAction SilentlyContinue
(& schtasks /run /tn ldinput 2>&1) | Out-Null
Start-Sleep -Seconds 8
$click = (Get-Content 'C:\px-signup\input_res.txt' -Raw -ErrorAction SilentlyContinue)
$s1 = Shot 'a_click'
Start-Sleep -Seconds 6
$s2 = Shot 'b_wait'
'click_res=' + ($click -replace "`r?`n", ' ')
'after=' + $s1 + ' later=' + $s2
