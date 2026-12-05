$logs = Get-ChildItem 'C:\px-signup\live_*_drv.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 12
"identities from the newest $($logs.Count) logs:"
foreach ($f in $logs) {
    $id = Select-String -Path $f.FullName -Pattern 'identity:' | Select-Object -Last 1
    $pc = Select-String -Path $f.FullName -Pattern 'name pre-check' | Select-Object -Last 1
    if ($id) {
        $line = ($id.Line -split 'identity:')[1]
        $p = if ($pc) { ($pc.Line -split 'name pre-check:')[1] } else { '-' }
        "{0,-40} | {1}" -f $line.Trim(), $p.Trim()
    }
}
