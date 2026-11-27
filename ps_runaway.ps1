$ErrorActionPreference = "SilentlyContinue"
$ncpu = [Environment]::ProcessorCount
$c = Get-Counter '\Process(msedgewebview2*)\% Processor Time' -SampleInterval 2 -MaxSamples 2
$tops = $c.CounterSamples | Where-Object { $_.CookedValue -gt 100 } |
        Sort-Object CookedValue -Descending | Select-Object -First 5
"top edge processes:"
$tops | ForEach-Object { "  pid={0} {1:N1}% of machine" -f $_.InstanceName, ($_.CookedValue / $ncpu) }

"--- mapping to window ---"
$all = Get-CimInstance Win32_Process
foreach ($t in $tops) {
  $pid_ = [int]$t.InstanceName
  $p = $all | Where-Object { $_.ProcessId -eq $pid_ }
  if (-not $p) { continue }
  # walk up to the owning host and find the profile in its command line
  $par = $p
  for ($i = 0; $i -lt 4; $i++) {
    $up = $all | Where-Object { $_.ProcessId -eq $par.ParentProcessId }
    if (-not $up) { break }
    $par = $up
    if ($par.CommandLine -match "webview2_host") { break }
  }
  $slot = "?"
  $cl = ($all | Where-Object { $_.CommandLine -match "wv2_live_" } | Where-Object { $_.ProcessId -eq $par.ProcessId })
  $m = [regex]::Match(($par.CommandLine + " " + $p.CommandLine), 'wv2_live_(\d+)')
  if ($m.Success) { $slot = $m.Groups[1].Value }
  "  edge_pid=$pid_ host_pid=$($par.ProcessId) slot=$slot host_cmd=" +
     ($par.CommandLine.Substring(0, [Math]::Min(60, $par.CommandLine.Length)))
}
