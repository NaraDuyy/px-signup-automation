$ErrorActionPreference = 'SilentlyContinue'
$all = Get-Content 'C:\px-signup\cdp_live.log'
$res = $all | Where-Object { $_ -match '^\s+w\d+:\s+\S+' } | Select-Object -Last 300
"--- last 300 result kinds ---"
$res | ForEach-Object { ($_ -split '\s+')[2] } | Group-Object | Sort-Object Count -Descending |
    ForEach-Object { "  " + $_.Name + " = " + $_.Count }
"--- px hold lines (any) ---"
"hold_on=" + (($all | Select-String -SimpleMatch 'px hold challenge up').Count)
"hold_cleared=" + (($all | Select-String -SimpleMatch 'hold cleared').Count)
"--- summaries ---"
($all | Select-String -SimpleMatch 'attempts=' | Select-Object -Last 2 | ForEach-Object { $_.Line })
