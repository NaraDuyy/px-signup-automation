$ErrorActionPreference = 'SilentlyContinue'
"hold_events anywhere:"
Get-ChildItem -Path 'C:\' -Filter 'hold_events.log' -Recurse -ErrorAction SilentlyContinue -Force |
    Select-Object -First 5 | ForEach-Object { "  " + $_.FullName + " " + $_.Length }
"cwd of a driver:"
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*stealth_driver*' } |
    Select-Object -First 2 | ForEach-Object { "  pid=" + $_.ProcessId + " cmd=" + ($_.CommandLine -replace '://[^@\s]+@','://***@') }
"recent px_hold results:"
$m = Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern 'px_hold' -SimpleMatch
"total=" + $m.Count
$m | Select-Object -Last 3 | ForEach-Object { "  " + $_.Line }
