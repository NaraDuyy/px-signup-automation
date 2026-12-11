$ErrorActionPreference = 'SilentlyContinue'
$p = 'C:\px-signup\hold_events.log'
if (Test-Path $p) { "--- hold_events (last 8) ---"; Get-Content $p -Tail 8 } else { "no hold_events" }
$res = Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern '^\s+w\d+:\s+\S+'
$last = $res | Select-Object -Last 600
"--- last 600 result kinds ---"
$last | ForEach-Object { ($_.Line -split '\s+')[2] } | Group-Object | Sort-Object Count -Descending |
    ForEach-Object { "  " + $_.Name + " = " + $_.Count }
