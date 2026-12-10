$ErrorActionPreference = 'SilentlyContinue'
$res = Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern '^\s+w\d+:\s+\S+'
$last = $res | Select-Object -Last 120
"--- last 120 result kinds ---"
$last | ForEach-Object { ($_.Line -split '\s+')[2] } | Group-Object | Sort-Object Count -Descending |
    ForEach-Object { "  " + $_.Name + " = " + $_.Count }
$s = Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern 'attempts='
"--- last summary ---"
$s | Select-Object -Last 1 | ForEach-Object { $_.Line }
"hold_events_exists=" + (Test-Path 'C:\px-signup\hold_events.log')
