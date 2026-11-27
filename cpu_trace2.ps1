# One-shot: sample CPU for 120s and restart the fleet at t=8s, so the boot
# storm is captured in the same series. Prints everything at the end, so run it
# in the foreground (or redirect at the shell level, not via Start-Process).
param([int]$Seconds = 120, [int]$RestartAt = 8, [string]$Tag = "trace")
$out = @()
$start = Get-Date
$restarted = $false
for ($i = 0; $i -lt ($Seconds / 2); $i++) {
  $t = [int]((Get-Date) - $start).TotalSeconds
  if (-not $restarted -and $t -ge $RestartAt) {
    $restarted = $true
    schtasks /end /tn px-cdp-live | Out-Null
    Get-CimInstance Win32_Process | Where-Object {
      ($_.Name -like "python*" -and $_.CommandLine -match "run_cdp_live|webview2_host")
    } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    schtasks /run /tn px-cdp-live | Out-Null
    $out += "$t t=RESTART"
  }
  $c = (Get-Counter '\Processor(_Total)\% Processor Time' -MaxSamples 1).CounterSamples[0].CookedValue
  $edge = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)
  $py = @(Get-Process python -ErrorAction SilentlyContinue)
  $out += "$t cpu=$([math]::Round($c,1))% edge=$($edge.Count) py=$($py.Count) rss=$([math]::Round((($edge | Measure-Object WorkingSet64 -Sum).Sum)/1MB,0))MB"
  Start-Sleep -Seconds 2
}
$out | ForEach-Object { "[$Tag] $_" }
