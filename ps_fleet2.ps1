$out = 'C:\px-signup\fleet2.txt'
$lines = @()
$lines += "wv2=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$lines += "python=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$lines += "cmd=" + @(Get-Process cmd -ErrorAction SilentlyContinue).Count
$procs = @(Get-CimInstance Win32_Process)
foreach ($p in $procs) {
    $cl = $p.CommandLine
    if (-not $cl) { continue }
    if ($cl -like '*cdp_loop*' -or $cl -like '*run_cdp_live*' -or $cl -like '*webview2_host*') {
        $lines += ("KILL pid=" + $p.ProcessId + " " + $cl.Substring(0, [Math]::Min(140, $cl.Length)))
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    }
}
Start-Sleep -Seconds 3
# any cmd.exe running a batch named cdp_loop*
Get-Process cmd -ErrorAction SilentlyContinue | ForEach-Object {
    Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 3
foreach ($e in @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)) { Stop-Process -Id $e.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 4
$lines += "after wv2=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$lines += "after python=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$lines += "after cmd=" + @(Get-Process cmd -ErrorAction SilentlyContinue).Count
$lines += "roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$lines += "cpu=" + $cpu
$lines | Out-File $out -Encoding ascii
