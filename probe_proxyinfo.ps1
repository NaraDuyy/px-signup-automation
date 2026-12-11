$ErrorActionPreference = 'SilentlyContinue'
$p = 'C:\px-signup\proxy.txt'
$lines = @(Get-Content $p | Where-Object { $_.Trim() -ne '' })
"lines=" + $lines.Count
$hp = @{}
foreach ($l in $lines) {
    $m = [regex]::Match($l, '@([^:@/]+:\d+)')
    if ($m.Success) { $hp[$m.Groups[1].Value] = 1 }
}
"distinct_hostport=" + $hp.Count
($hp.Keys | Select-Object -First 3) | ForEach-Object { "  hp=" + $_ }
"first_line_masked=" + ($lines[0] -replace '://([^:]+):([^@]+)@', '://$1:***@' -replace '^([a-z]+)://(.{6})[^:]*', '$1://$2...')
"user_shape=" + ([regex]::Match($lines[0], '://([^:]+):').Groups[1].Value -replace '\d{4,}', 'N')
"--- curl through line 1 (IP only) ---"
$ip = & curl.exe -s -x $lines[0] --max-time 15 https://api.ipify.org 2>$null
"exit_ip=" + $ip
"--- direct (no proxy) for comparison ---"
$d = & curl.exe -s --max-time 15 https://api.ipify.org 2>$null
"host_ip=" + $d
