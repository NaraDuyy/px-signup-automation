$ErrorActionPreference = "SilentlyContinue"
"=== python processes ==="
Get-CimInstance Win32_Process | Where-Object { $_.Name -like "python*" } | ForEach-Object {
  $cl = $_.CommandLine
  $tag = "other"
  if ($cl -match "run_cdp_live") { $tag = "RUNNER" }
  elseif ($cl -match "webview2_host") { $tag = "HOST" }
  elseif ($cl -match "stealth_driver") { $tag = "DRIVER" }
  $started = $_.CreationDate
  "py pid=$($_.ProcessId) parent=$($_.ParentProcessId) tag=$tag started=$($started.ToString('HH:mm:ss'))"
}
"=== counts ==="
$runners = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -like "python*" -and $_.CommandLine -match "run_cdp_live" })
$hosts = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -like "python*" -and $_.CommandLine -match "webview2_host" })
$drivers = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -like "python*" -and $_.CommandLine -match "stealth_driver" })
$edge = @(Get-Process msedgewebview2)
"runners=$($runners.Count) hosts=$($hosts.Count) drivers=$($drivers.Count) edge_procs=$($edge.Count)"
"=== runner start times ==="
$runners | ForEach-Object { "  runner pid=$($_.ProcessId) started=" + $_.CreationDate.ToString("HH:mm:ss") }
