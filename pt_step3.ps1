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
(& $a -s $d shell input tap 360 523) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 2
Shot 'i_user'
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell logcat -c) | Out-Null
(& $a -s $d shell input tap 360 877) | Out-Null
Start-Sleep -Seconds 22
Shot 'j_after'
$ok = ((& $a -s $d logcat -d -t 400 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
& $L ('done_ok=' + [bool]$ok)
(& $a -s $d shell logcat -d -t 1500) | Out-File 'C:\px-signup\pt_logcat2.txt' -Encoding UTF8
(Select-String -Path 'C:\px-signup\pt_logcat2.txt' -Pattern 'signup|SignUp|challenge|INIT_STATE|HttpResponse.*status:(4|5)' -CaseSensitive:$false | Select-Object -Last 20) | ForEach-Object { $_.Line.Trim().Substring(0, [Math]::Min(200, $_.Line.Trim().Length)) } | Set-Content 'C:\px-signup\pt_hits2.txt' -Encoding UTF8
