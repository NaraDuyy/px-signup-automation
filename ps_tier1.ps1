# Opus Tier-1 metrics: commit pressure, per-tree memory, crashes, disk latency, CPU split.
$ErrorActionPreference = "SilentlyContinue"

function CounterAvg($path) {
  $c = Get-Counter $path -SampleInterval 2 -MaxSamples 3 -EA SilentlyContinue
  if (-not $c) { return "n/a" }
  [math]::Round(($c.CounterSamples | Measure-Object -Property CookedValue -Average).Average, 2)
}

"=== MEMORY (commit pressure) ==="
$os = Get-CimInstance Win32_OperatingSystem
$commitLimitMB = [math]::Round(($os.TotalVirtualMemorySize) / 1024)
$commitUsedMB = [math]::Round(($os.TotalVirtualMemorySize - $os.FreeVirtualMemory) / 1024)
"commit_used_MB: $commitUsedMB"
"commit_limit_MB: $commitLimitMB"
"commit_pct: " + [math]::Round($commitUsedMB / $commitLimitMB * 100, 1)
"avail_MB: " + [math]::Round($os.FreePhysicalMemory / 1024)
"pages_per_sec: " + (CounterAvg '\Memory\Pages/sec')
"committed_pct_counter: " + (CounterAvg '\Memory\% Committed Bytes In Use')

"=== CPU SPLIT ==="
"cpu_user_pct: " + (CounterAvg '\Processor(_Total)\% User Time')
"cpu_priv_pct: " + (CounterAvg '\Processor(_Total)\% Privileged Time')
"ctx_switches_per_sec: " + (CounterAvg '\System\Context Switches/sec')
"sys_calls_per_sec: " + (CounterAvg '\System\System Calls/sec')
"proc_queue: " + (CounterAvg '\System\Processor Queue Length')

"=== DISK LATENCY ==="
"disk_read_ms: " + (CounterAvg '\PhysicalDisk(_Total)\Avg. Disk sec/Read')
"disk_write_ms: " + (CounterAvg '\PhysicalDisk(_Total)\Avg. Disk sec/Write')
"disk_queue: " + (CounterAvg '\PhysicalDisk(_Total)\Current Disk Queue Length')

"=== PER-HOST TREE (host python + children) ==="
$all = Get-CimInstance Win32_Process
$hosts = $all | Where-Object { $_.CommandLine -match 'webview2_host' }
foreach ($h in $hosts) {
  $tree = @($h)
  $frontier = @($h.ProcessId)
  for ($i = 0; $i -lt 3; $i++) {
    $kids = $all | Where-Object { $frontier -contains $_.ParentProcessId }
    if (-not $kids) { break }
    $tree += $kids
    $frontier = $kids.ProcessId
  }
  $rss = [math]::Round((($tree | Measure-Object WorkingSetSize -Sum).Sum) / 1MB)
  $procs = $tree.Count
  $port = ([regex]::Match($h.CommandLine, '(?i)wv2_live_(\d+)')).Groups[1].Value
  "tree port_slot=$port hostpid=$($h.ProcessId) procs=$procs rss_MB=$rss"
}

"=== CRASH EVENTS (last 24h) ==="
$ev = Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddHours(-24)} -EA SilentlyContinue |
      Where-Object { $_.Message -match 'msedgewebview2|WebView2' }
"crash_events_24h: " + @($ev).Count
$ev | Select-Object -First 3 | ForEach-Object { "  " + $_.TimeCreated + " | " + $_.ProviderName }
