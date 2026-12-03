$d = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process |
     Where-Object { $_.Name -ne '_Total' -and $_.Name -ne 'Idle' } |
     Sort-Object PercentProcessorTime -Descending |
     Select-Object -First 8
foreach ($p in $d) {
    "{0,-28} pct={1,4}  ws_mb={2,6}" -f $p.Name, [int]$p.PercentProcessorTime, [int]($p.WorkingSetPrivate / 1MB)
}
'--- defender ---'
$mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
"realtime_enabled=" + $mp.RealTimeProtectionEnabled
$pref = Get-MpPreference -ErrorAction SilentlyContinue
"exclusion_paths=" + (($pref.ExclusionPath) -join ';')
'--- disk ---'
Get-CimInstance Win32_PerfFormattedData_PerfDisk_LogicalDisk |
    Where-Object { $_.Name -eq 'C:' } |
    ForEach-Object { "disk_read_pct=" + [int]$_.PercentDiskReadTime + " write_pct=" + [int]$_.PercentDiskWriteTime + " queue=" + $_.CurrentDiskQueueLength }
