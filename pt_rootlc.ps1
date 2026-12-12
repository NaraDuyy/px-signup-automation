$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$out = @()
foreach ($i in $slots) {
    (& $lc quit --index $i) | Out-Null
    Start-Sleep -Seconds 2
    $r = ((& $lc modify --index $i --root 1 2>&1) -join ' ')
    $out += ("${i}:" + $r)
}
'root_set=' + ($out -join ' | ')
Set-Content 'C:\px-signup\instances.txt' (($slots) -join "`r`n") -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 3
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
'boot_started'
