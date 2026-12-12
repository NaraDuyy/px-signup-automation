$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
(& $a connect $d) | Out-Null
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/q.png) | Out-Null
    (& $a -s $d pull /sdcard/q.png ("C:\px-signup\shots\hold_$n.png")) | Out-Null
    $sz = (Get-Item ("C:\px-signup\shots\hold_$n.png")).Length
    & $L "hold_$n=$sz"
    $sz
}
$b = Shot 'before'
# real press: down, small move, long hold, release
(& $a -s $d shell input swipe 360 302 363 305 6000) | Out-Null
$m = Shot 'mid'
Start-Sleep -Seconds 4
$a2 = Shot 'after'
'before=' + $b + ' mid=' + $m + ' after=' + $a2
