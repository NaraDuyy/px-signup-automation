$ErrorActionPreference = 'SilentlyContinue'
"python=" + (Get-Process python).Count
"wv2=" + (Get-Process msedgewebview2).Count
"cmd=" + (Get-Process cmd).Count
$h = Get-ChildItem 'C:\px-signup\live_*_host.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 3
"--- newest host logs ---"
$h | ForEach-Object { "  " + $_.Name + "  " + $_.LastWriteTime.ToString('HH:mm:ss') + "  " + $_.Length }
$d = Get-ChildItem 'C:\px-signup\live_*_drv.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"newest_drv=" + $d.Name + " " + $d.LastWriteTime.ToString('HH:mm:ss')
"--- last 3 results ---"
Get-Content 'C:\px-signup\cdp_live.log' -Tail 3
