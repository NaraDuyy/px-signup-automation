$ErrorActionPreference = 'SilentlyContinue'
$conns = Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -ge 9200 -and $_.LocalPort -le 9600 }
"listen_92xx_96xx=" + ($conns | Measure-Object).Count
($conns | Select-Object -First 8 | ForEach-Object { "  port=" + $_.LocalPort + " pid=" + $_.OwningProcess })
$py = Get-Process python | Measure-Object
"python_procs=" + $py.Count
$wv = Get-Process msedgewebview2 | Measure-Object
"wv2_procs=" + $wv.Count
"--- newest vp_refill / error lines ---"
Get-Content 'C:\px-signup\cdp_live.log' -Tail 6
