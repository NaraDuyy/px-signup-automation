$ErrorActionPreference = 'SilentlyContinue'
$line = (Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_ -match '\S' } | Select-Object -First 1).Trim()
if ($line -notmatch '://') { $line = "http://$line" }
"shape: has_sess=" + ($line -match '-sess-') + " has_session=" + ($line -match '-session-')

function IPs($url, $n) {
    $out = @()
    for ($i = 0; $i -lt $n; $i++) {
        $ip = & curl.exe -s -x $url --max-time 12 https://api.ipify.org 2>$null
        $out += $ip
    }
    return $out
}

"--- A: line used as-is (it already carries -sess-...) ---"
$a = IPs $line 3
"  ips: " + ($a -join ' ')
"  stable=" + (($a | Select-Object -Unique).Count -eq 1)

# B: what sticky_line builds when it does not recognise the token
$u = [regex]::Match($line, '://([^:]+):([^@]+)@(.+)$')
if ($u.Success) {
    $sid = -join ((48..57) + (97..122) | Get-Random -Count 10 | ForEach-Object { [char]$_ })
    $b = "http://" + $u.Groups[1].Value + "-session-" + $sid + ":" + $u.Groups[2].Value + "@" + $u.Groups[3].Value
    "--- B: username with an appended -session-<id> ---"
    $ips = IPs $b 3
    "  ips: " + ($ips -join ' ')
    "  stable=" + (($ips | Select-Object -Unique).Count -eq 1)
}
