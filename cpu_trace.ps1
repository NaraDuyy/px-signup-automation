# Sample total CPU and browser process count every 2s, to see what a mass
# window start costs (boot storm) versus steady state.
param([int]$Seconds = 150)
$out = @()
$start = Get-Date
for ($i = 0; $i -lt ($Seconds / 2); $i++) {
  $c = (Get-Counter '\Processor(_Total)\% Processor Time' -MaxSamples 1).CounterSamples[0].CookedValue
  $edge = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)
  $py = @(Get-Process python -ErrorAction SilentlyContinue)
  $edgeCpu = ($edge | Measure-Object CPU -Sum).Sum
  $t = [int]((Get-Date) - $start).TotalSeconds
  $out += [pscustomobject]@{
    t = $t
    cpu = [math]::Round($c, 1)
    edge_procs = $edge.Count
    py_procs = $py.Count
    edge_cpu_s = [math]::Round($edgeCpu, 0)
    edge_rss_MB = [math]::Round((($edge | Measure-Object WorkingSet64 -Sum).Sum)/1MB, 0)
  }
  Start-Sleep -Seconds 2
}
$out | ForEach-Object { "$($_.t)s cpu=$($_.cpu)% edge=$($_.edge_procs) py=$($_.py_procs) edge_cpu_s=$($_.edge_cpu_s) rss=$($_.edge_rss_MB)MB" }
