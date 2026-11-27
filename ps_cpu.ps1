$ErrorActionPreference = "SilentlyContinue"
$ncpu = [Environment]::ProcessorCount
"ncpu=$ncpu"
"=== top processes by current CPU ==="
$c = Get-Counter '\Process(*)\% Processor Time' -SampleInterval 2 -MaxSamples 2
$c.CounterSamples | Where-Object { $_.CookedValue -gt 50 -and $_.InstanceName -ne "_total" -and $_.InstanceName -ne "idle" } |
  Sort-Object CookedValue -Descending | Select-Object -First 8 | ForEach-Object {
    "  {0,-28} {1,6:N1}%" -f $_.InstanceName, ($_.CookedValue / $ncpu)
  }

"=== defender ==="
$p = Get-MpPreference
"excl_paths: " + (($p.ExclusionPath) -join ";")
"excl_procs: " + (($p.ExclusionProcess) -join ";")
$s = Get-MpComputerStatus
"realtime: " + $s.RealTimeProtectionEnabled
"behavior_monitor: " + $s.BehaviorMonitorEnabled
"antivirus_enabled: " + $s.AntivirusEnabled

"=== interactive extras ==="
"taskmgr_running: " + [bool](Get-Process Taskmgr -ErrorAction SilentlyContinue)
