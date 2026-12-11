$c = Get-NetTCPConnection -LocalPort 18080 -State Listen -ErrorAction SilentlyContinue
"listen_18080=" + (($c | Measure-Object).Count)
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'"
"python_count=" + (($py | Measure-Object).Count)
foreach ($p in $py) {
    $cl = $p.CommandLine
    if ($cl) { "pid=$($p.ProcessId) " + $cl.Substring(0, [Math]::Min(110, $cl.Length)) }
}
$r = & curl.exe -s -m 12 -o NUL -w '%{http_code}' -x http://127.0.0.1:18080 https://api.ipify.org
"relay_curl=$r"
