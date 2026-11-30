# One line per minute: ts, cpu%, free GB, python, edge, total procs, handles,
# context switches/sec, hard faults/sec.
# The last three are the metrics that actually predict the concurrency knee:
# CPU% is an average and hides SMT contention, while context switches and
# process-creation cost bend first.
$cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
if ($null -eq $cpu) { $cpu = 0 }
$os = Get-CimInstance Win32_OperatingSystem
$free = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
$py = @(Get-Process python -ErrorAction SilentlyContinue).Count
$edge = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$all = @(Get-Process -ErrorAction SilentlyContinue)
$procs = $all.Count
$handles = [int](($all | Measure-Object -Property HandleCount -Sum).Sum)

$ctx = 0
$hard = 0
try {
    $c = Get-Counter '\System\Context Switches/sec', '\Memory\Pages Input/sec' -ErrorAction Stop
    foreach ($s in $c.CounterSamples) {
        if ($s.Path -like '*context switches*') { $ctx = [int]$s.CookedValue }
        elseif ($s.Path -like '*pages input*') { $hard = [int]$s.CookedValue }
    }
} catch { }

$line = "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')),$([int]$cpu),$free,$py,$edge,$procs,$handles,$ctx,$hard"
Add-Content -Path "C:\px-signup\stats.csv" -Value $line
