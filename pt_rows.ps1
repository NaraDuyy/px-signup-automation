$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue) | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 6
'boxes_after_kill=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
$rows = & $ld list2 2>&1
foreach ($r in $rows) {
    $p = $r -split ','
    if ($p.Count -ge 10) { '' + $p[0] + '|' + $p[1] + '|run=' + $p[4] + '|w=' + $p[7] + '|h=' + $p[8] + '|dpi=' + $p[9] }
}
