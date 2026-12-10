$ErrorActionPreference = 'SilentlyContinue'
$lines = Get-Content 'C:\px-signup\proxy.txt' | Where-Object { ($_ -split ':').Count -ge 4 }
"pool_lines=" + $lines.Count
$sample = $lines | Get-Random -Count ([Math]::Min(12, $lines.Count))
$ok = 0; $bad = 0; $n = 0
foreach ($l in $sample) {
    $n++
    # lines are host:port:user:password, so curl needs user:pass@host:port
    $p = $l -split ':'
    $url = "http://{0}:{1}@{2}:{3}" -f $p[2], $p[3], $p[0], $p[1]
    $out = & curl.exe -s -x $url --max-time 10 https://api.ipify.org 2>$null
    if ($out -match '^\d+\.\d+\.\d+\.\d+$') { $ok++; "  #$n OK   exit=$out" }
    else { $bad++; "  #$n FAIL" }
}
"ok=$ok bad=$bad"
