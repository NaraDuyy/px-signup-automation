# '% Processor Time' on a multi-socket box reports per-socket values that do not
# add up; '% Processor Utility' (Processor Information) is what Task Manager
# shows and is stable across sockets.
$c = Get-Counter '\Processor Information(_Total)\% Processor Utility' -SampleInterval 2 -MaxSamples 5
$v = $c.CounterSamples | ForEach-Object { [int]$_.CookedValue }
"utility_samples=" + ($v -join ',')
"utility_avg=" + [int](($v | Measure-Object -Average).Average)
"host_cpu_time_1s_test="
$t0 = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor | Where-Object { $_.Name -eq '_Total' }).PercentProcessorTime
"perfos_total=" + $t0
