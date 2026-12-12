param([string]$U = 'ldzstep7701')
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_step.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/ss.png) | Out-Null
    (& $a -s $d pull /sdcard/ss.png ("C:\px-signup\shots\" + $U + "_$n.png")) | Out-Null
    $sz = (Get-Item ("C:\px-signup\shots\" + $U + "_$n.png")).Length
    & $L "shot_$n=$sz"
}
(& $a connect $d) | Out-Null
# 2021 -> 2005
for ($i = 0; $i -lt 16; $i++) { (& $a -s $d shell input swipe 561 950 561 730 100) | Out-Null; Start-Sleep -Milliseconds 1000 }
Start-Sleep -Seconds 2
Shot 'f_year'
(& $a -s $d shell input tap 192 870) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 392 870) | Out-Null
Start-Sleep -Seconds 2
Shot 'g_md'
(& $a -s $d shell input tap 360 1073) | Out-Null
Start-Sleep -Seconds 5
Shot 'h_form'
