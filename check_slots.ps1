$log = 'C:\px-signup\cdp_live.log'
Get-Content $log -Tail 60 |
    Where-Object { $_ -match 'cdp_dead|host_gone|spawn|respawn|Traceback|Error' } |
    Select-Object -Last 8 |
    ForEach-Object { $_.Trim() }
'---'
"edge=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
"memfree_gb=" + [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB)
"last_lines:"
Get-Content $log -Tail 3 | ForEach-Object { $_.Trim() }
