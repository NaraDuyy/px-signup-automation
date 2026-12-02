$p = Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue
$r = @($p | Where-Object { $_.CommandLine -like '*run_cdp_live*' })
"runners=" + $r.Count
$r | ForEach-Object { "  pid={0} started={1}" -f $_.ProcessId, $_.CreationDate.ToString("MM-dd HH:mm") }
$w = @($p | Where-Object { $_.CommandLine -like '*webview2_host*' })
"hosts=" + $w.Count
$s = @($p | Where-Object { $_.CommandLine -like '*stealth_driver*' })
"sgn=" + $s.Count
$v = (Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 2 -MaxSamples 3).CounterSamples |
     ForEach-Object { [int]$_.CookedValue }
"cpu=" + [int](($v | Measure-Object -Average).Average)
