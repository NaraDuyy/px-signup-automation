# Host-level snapshot: CPU, memory, disk, per-process cost, proxy RTT.
$ErrorActionPreference = "SilentlyContinue"
"=== CPU (5 samples, 2s) ==="
$c = Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 2 -MaxSamples 5
$vals = $c.CounterSamples | ForEach-Object { [math]::Round($_.CookedValue, 1) }
"cpu_samples: " + ($vals -join ",")
"cpu_avg: " + [math]::Round(($vals | Measure-Object -Average).Average, 1)

"=== MEMORY ==="
$os = Get-CimInstance Win32_OperatingSystem
"free_MB: " + [math]::Round($os.FreePhysicalMemory / 1024)
"total_MB: " + [math]::Round($os.TotalVisibleMemorySize / 1024)
"commit_MB: " + [math]::Round(($os.TotalVirtualMemorySize - $os.FreeVirtualMemory) / 1024)

"=== DISK ==="
$d = Get-PSDrive C
"free_GB: " + [math]::Round($d.Free / 1GB, 1)
$q = Get-Counter '\PhysicalDisk(_Total)\Current Disk Queue Length' -MaxSamples 1
"disk_queue: " + [math]::Round(($q.CounterSamples | Measure-Object -Property CookedValue -Average).Average, 2)

"=== PROCESSES ==="
$edge = Get-Process msedgewebview2
"edge_procs: " + $edge.Count
"edge_rss_MB: " + [math]::Round(($edge | Measure-Object WorkingSet64 -Sum).Sum / 1MB)
"edge_cpu_s: " + [math]::Round(($edge | Measure-Object CPU -Sum).Sum, 0)
$py = Get-Process python
"py_procs: " + $py.Count
"py_rss_MB: " + [math]::Round(($py | Measure-Object WorkingSet64 -Sum).Sum / 1MB)
"py_cpu_s: " + [math]::Round(($py | Measure-Object CPU -Sum).Sum, 0)

"=== PER-BROWSER RSS (by profile, MB) ==="
Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" |
  ForEach-Object {
    $cl = $_.CommandLine
    $m = [regex]::Match($cl, 'wv2_live_(\d+)')
    if ($m.Success) { "$($m.Groups[1].Value) $([math]::Round($_.WorkingSetSize/1MB))" }
  } | Sort-Object | ForEach-Object { "slot_rss: " + $_ }

"=== PROXY RTT (TCP connect, ms) ==="
foreach ($i in 1..3) {
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $t = New-Object System.Net.Sockets.TcpClient
  try { $ok = $t.ConnectAsync("na-dc.vaultproxies.com", 10808).Wait(4000) } catch { $ok = $false }
  $sw.Stop()
  if ($ok) { "proxy_connect_ms: " + $sw.ElapsedMilliseconds } else { "proxy_connect_ms: timeout" }
  $t.Close()
}
