$ErrorActionPreference = 'SilentlyContinue'
# 1) does curl work at all from this host, without a proxy?
$direct = & curl.exe -s --max-time 8 https://api.ipify.org 2>$null
"direct=" + $direct

# 2) shape of one pool line, with every secret masked
$l = (Get-Content 'C:\px-signup\proxy.txt' | Where-Object { ($_ -split ':').Count -ge 4 } | Select-Object -First 1)
$p = $l -split ':'
"fields=" + $p.Count + " host=" + $p[0] + " port=" + $p[1] + " userlen=" + $p[2].Length + " has_session=" + ($p[2] -match 'session')

# 3) one probe with the real reason kept, credentials masked
$url = "http://{0}:{1}@{2}:{3}" -f $p[2], $p[3], $p[0], $p[1]
$err = & curl.exe -s -o NUL -w "%{http_code}" -x $url --max-time 12 https://api.ipify.org 2>&1
"code=$err exit=$LASTEXITCODE"

# 4) same but to http (no TLS through the proxy)
$err2 = & curl.exe -s -o NUL -w "%{http_code}" -x $url --max-time 12 http://api.ipify.org 2>&1
"code_http=$err2 exit_http=$LASTEXITCODE"

# 5) raw TCP reachability of the proxy endpoint, no credentials involved
$t = Test-NetConnection -ComputerName $p[0] -Port $p[1] -InformationLevel Quiet
"tcp_reachable=" + $t
