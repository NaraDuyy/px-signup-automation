$ErrorActionPreference = 'SilentlyContinue'
$log = 'C:\px-signup\dupes9.txt'
$all = Get-CimInstance Win32_Process -Filter "Name='python.exe'"
"py_total=" + @($all).Count | Out-File $log -Encoding ascii
$run = $all | Where-Object { $_.CommandLine -match 'run_cdp_live\.py' }
"launchers=" + @($run).Count | Out-File $log -Append -Encoding ascii
$run | ForEach-Object { "  pid=" + $_.ProcessId + " ppid=" + $_.ParentProcessId + " " + $_.CommandLine } | Out-File $log -Append -Encoding ascii
$hosts = $all | Where-Object { $_.CommandLine -match 'webview2_host\.py' }
"hosts=" + @($hosts).Count | Out-File $log -Append -Encoding ascii
$cmd = Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -match 'cdp_loop' }
"cmd_loops=" + @($cmd).Count | Out-File $log -Append -Encoding ascii
$cmd | ForEach-Object { "  cmd pid=" + $_.ProcessId + " ppid=" + $_.ParentProcessId + " " + $_.CommandLine } | Out-File $log -Append -Encoding ascii
