$d = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process |
     Where-Object { $_.Name -like 'python*' } |
     Sort-Object PercentProcessorTime -Descending |
     Select-Object -First 3
foreach ($p in $d) {
    $proc = Get-CimInstance Win32_Process -Filter ("ProcessId=" + $p.IDProcess) -ErrorAction SilentlyContinue
    "{0} pid={1} pct={2} cmd={3}" -f $p.Name, $p.IDProcess, [int]$p.PercentProcessorTime, $proc.CommandLine
}
