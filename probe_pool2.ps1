$ErrorActionPreference = 'SilentlyContinue'
# lines are full URLs (http://user:pass@host:port) per proxy_config.parse
$lines = Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_ -match '\S' }
"pool_lines=" + $lines.Count
$sample = $lines | Get-Random -Count ([Math]::Min(12, $lines.Count))
$ok = 0; $bad = 0; $n = 0
foreach ($l in $sample) {
    $n++
    $x = $l.Trim()
    if ($x -notmatch '://') { $x = "http://$x" }
    $out = & curl.exe -s -x $x --max-time 10 https://api.ipify.org 2>$null
    if ($out -match '^\d+\.\d+\.\d+\.\d+$') { $ok++; "  #$n OK   exit=$out" } else { $bad++; "  #$n FAIL" }
}
"ok=$ok bad=$bad"
