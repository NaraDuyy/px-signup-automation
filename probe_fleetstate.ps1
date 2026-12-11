$ErrorActionPreference = 'SilentlyContinue'
"--- tasks ---"
schtasks /query /fo csv | ConvertFrom-Csv | Where-Object { $_.TaskName -match 'WinCache|cdp|px_' } |
  ForEach-Object { "  " + $_.TaskName + "  [" + $_.Status + "]" }
"--- python fleet procs ---"
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live|webview2_host' } |
  ForEach-Object { "  pid=" + $_.ProcessId + " " + $_.CommandLine.Substring(0, [Math]::Min(120, $_.CommandLine.Length)) }
"--- msedgewebview2 ---"
"count=" + ((Get-Process msedgewebview2 -ErrorAction SilentlyContinue) | Measure-Object).Count
"--- cdp_loop.bat first lines ---"
Get-Content 'C:\px-signup\cdp_loop.bat' -TotalCount 12
