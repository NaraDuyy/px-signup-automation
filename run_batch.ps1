param([int]$Count = 9, [int]$StartSess = 4)
$log = 'C:\px-signup\batch.log'
function B($m) { Add-Content $log ((Get-Date).ToString('HH:mm:ss') + ' BATCH ' + $m) }
$ps = 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
B "START count=$Count start_sess=$StartSess"
$ok = 0; $bad = 0
for ($i = 0; $i -lt $Count; $i++) {
    $u = 'ldz' + (-join ((48..57) | Get-Random -Count 7 | ForEach-Object { [char]$_ }))
    $p = 'Pt' + (-join ((48..57) | Get-Random -Count 9 | ForEach-Object { [char]$_ })) + '!a'
    $sess = (($StartSess + $i - 1) % 10) + 1
    B "attempt $($i+1)/$Count user=$u sess=$sess"
    $o = & $ps -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\ld_signup.ps1' -U $u -P $p -Sess $sess 2>&1 | Out-String
    $rc = $LASTEXITCODE
    if ($rc -eq 0) { $ok++ ; B "OK $u" } else { $bad++; B "FAIL $u rc=$rc"; Add-Content 'C:\px-signup\ld_failed.txt' ($u + ':' + $p) }
    Start-Sleep -Seconds 5
}
B "DONE ok=$ok fail=$bad"
