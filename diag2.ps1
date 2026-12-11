"--- top cpu (cumulative seconds) ---"
Get-Process | Sort-Object CPU -Descending | Select-Object -First 8 | ForEach-Object { "$($_.ProcessName) pid=$($_.Id) cputime=$([math]::Round($_.CPU,0))s ws=$([math]::Round($_.WorkingSet64/1MB))MB" }
"--- services ---"
Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'ld|vbox|XuanZhi|leidian' } | ForEach-Object { "$($_.Name) $($_.Status)" }
"--- ld procs ---"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'dn|Ld9|vbox|leidian' } | ForEach-Object { "$($_.ProcessName) pid=$($_.Id)" }
"--- vt ---"
(Get-CimInstance Win32_Processor | Select-Object -First 1).VirtualizationFirmwareEnabled
(Get-CimInstance Win32_ComputerSystem).HypervisorPresent
