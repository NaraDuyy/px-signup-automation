$ErrorActionPreference = 'SilentlyContinue'
$lines = (Get-Content 'C:\px-signup\nettify.txt') | Where-Object { $_ -match '@' } | ForEach-Object { $_.Trim() }
"count=" + $lines.Count
$i = 0
$ips = @()
foreach ($l in $lines) {
    $i++
    $hp = ($l -split '@')[-1]
    $code = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 15 -x ("http://" + $l) 'https://api.ipify.org' 2>$null) -join ''
    $ip = (& curl.exe -s --max-time 15 -x ("http://" + $l) 'https://api.ipify.org' 2>$null) -join ''
    if ($ip -match '^\d+\.\d+\.\d+\.\d+$') { $ips += $ip }
    "idx=" + $i + " gw=" + $hp + " code=" + $code + " exit=" + $ip
}
"--- geo ---"
foreach ($ip in ($ips | Select-Object -Unique)) {
    $g = (& curl.exe -s --max-time 12 ("http://ip-api.com/json/" + $ip + "?fields=status,countryCode,country,as") 2>$null) -join ''
    "  " + $ip + " " + $g
}
