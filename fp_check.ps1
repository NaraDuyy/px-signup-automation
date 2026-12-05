$d = 'C:\px-signup'
$logs = Get-ChildItem "$d\live_*_drv.log" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 12
"logs checked: $($logs.Count)"
$ok = 0; $fail = 0; $none = 0
foreach ($f in $logs) {
    $app = Select-String -Path $f.FullName -Pattern 'fingerprint applied' -ErrorAction SilentlyContinue
    $bad = Select-String -Path $f.FullName -Pattern 'fingerprint failed' -ErrorAction SilentlyContinue
    if ($bad) { $fail++; "FAIL  {0}: {1}" -f $f.Name, $bad[-1].Line.Trim() }
    elseif ($app) { $ok++ }
    else { $none++ }
}
"applied=$ok failed=$fail missing=$none"
"--- webgl debug lines (newest 4):"
$logs | Select-Object -First 4 | ForEach-Object {
    $w = Select-String -Path $_.FullName -Pattern 'effective webgl' | Select-Object -Last 1
    if ($w) { "{0}: {1}" -f $_.Name, $w.Line.Trim() }
}
