$out = 'C:\px-signup\fleetstop.txt'
$lines = @()
# stop the fleet launcher and all webview2 processes
$killers = @('cdp_loop_tpl10b.bat', 'run_cdp_live.py', 'webview2_host.py', 'stealth_driver.py')
$procs = @(Get-CimInstance Win32_Process)
$n = 0
foreach ($p in $procs) {
    $cl = $p.CommandLine
    if (-not $cl) { continue }
    foreach ($k in $killers) {
        if ($cl -like ('*' + $k + '*')) {
            Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
            $n++
            break
        }
    }
}
$lines += "killed_cmd=$n"
$edge = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)
$lines += "wv2_before=" + $edge.Count
foreach ($e in $edge) { Stop-Process -Id $e.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 4
$lines += "wv2_after=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$lines += "py_after=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$lines += "roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
# disable the fleet's scheduled tasks so it does not come back
foreach ($t in @('px_boot', 'px_s1', 'px_loop')) {
    & schtasks /change /tn $t /disable 2>$null | Out-Null
}
$lines += "tasks_disabled"
$lines | Out-File $out -Encoding ascii
