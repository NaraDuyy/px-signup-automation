$ErrorActionPreference = 'SilentlyContinue'
$log = 'C:\px-signup\diag9.txt'
$lines = @()
$lines += "--- newest host logs ---"
$hl = Get-ChildItem C:\px-signup\live_*_host.log | Sort-Object LastWriteTime -Descending | Select-Object -First 3
foreach ($h in $hl) {
    $lines += "== " + $h.Name
    $lines += (Get-Content $h.FullName -Tail 6)
}
$lines += "--- newest driver logs ---"
$dl = Get-ChildItem C:\px-signup\live_*_drv.log | Sort-Object LastWriteTime -Descending | Select-Object -First 3
foreach ($d in $dl) {
    $lines += "== " + $d.Name
    $lines += (Get-Content $d.FullName -Tail 8)
}
$lines += "--- error mix (last 4000 log lines) ---"
$tail = Get-Content C:\px-signup\cdp_live.log -Tail 4000
foreach ($pat in 'WinError 10061', 'WinError 10054', 'refused', 'exited', 'timeout', 'Timed out', 'no cdp', 'CDP', 'dead', 'gone') {
    $n = @($tail | Select-String -Pattern $pat -SimpleMatch).Count
    $lines += "  " + $pat + " = " + $n
}
$lines | Out-File $log -Encoding ascii
