$ErrorActionPreference = 'SilentlyContinue'
$f = Get-Item 'C:\px-signup\live_5_drv.log'
"drv5_mtime=" + $f.LastWriteTime.ToString('HH:mm:ss') + " now=" + (Get-Date).ToString('HH:mm:ss') + " size=" + $f.Length
$all = Get-Content 'C:\px-signup\cdp_live.log'
$res = $all | Where-Object { $_ -match '^\s+w\d+:\s+\S+' }
"result_lines=" + $res.Count
"--- kind tally (last 400 results) ---"
$last = $res | Select-Object -Last 400
$last | ForEach-Object { ($_ -split '\s+')[2] } | Group-Object | Sort-Object Count -Descending |
    ForEach-Object { "  " + $_.Name + " = " + $_.Count }
"--- last 12 results ---"
$last | Select-Object -Last 12
"--- summaries ---"
($all | Select-String -SimpleMatch 'attempts=' | Select-Object -Last 3 | ForEach-Object { $_.Line })
