$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pg7.txt'
$lines = @()
$curl = (Get-Command curl.exe -ErrorAction SilentlyContinue).Source
$lines += "curl=" + $curl
$line = (Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim().Length -gt 10 } | Select-Object -First 1).Trim()
$masked = $line -replace '//[^@]*@', '//***:***@'
$lines += "proxy=" + $masked
$d = & $curl --max-time 15 -s -o NUL -w "%{http_code}" https://www.roblox.com/ 2>&1
$lines += "direct_code=" + $d
$p = & $curl --max-time 25 -s -o NUL -w "%{http_code}" -x $line https://www.roblox.com/ 2>&1
$lines += "proxy_code=" + $p
$u = & $curl --max-time 25 -s -o NUL -w "%{http_code}" -x $line "https://users.roblox.com/v1/usernames/validate?username=testabc123&birthday=2005-01-01" 2>&1
$lines += "proxy_users_api_code=" + $u
$lines | Out-File $out -Encoding ascii
