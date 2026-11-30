# One line per minute: timestamp, CPU%, free RAM GB, python procs, edge procs.
# Written by a SYSTEM task, so no console window ever appears.
$cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
if ($null -eq $cpu) { $cpu = 0 }
$os = Get-CimInstance Win32_OperatingSystem
$free = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
$py = @(Get-Process python -ErrorAction SilentlyContinue).Count
$edge = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$line = "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')),$([int]$cpu),$free,$py,$edge"
Add-Content -Path "C:\px-signup\stats.csv" -Value $line
