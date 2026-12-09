$procs = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'cdp_loop|run_cdp_live' }
"runner_count=" + ($procs | Measure-Object).Count
$procs | ForEach-Object { "  pid=" + $_.ProcessId + " " + $_.Name + " start=" + $_.CreationDate }
"wv2=" + (Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Measure-Object).Count
$log = Get-Item C:\px-signup\cdp_live.log -ErrorAction SilentlyContinue
if ($log) { "log_mtime=" + $log.LastWriteTime + " size=" + $log.Length }
