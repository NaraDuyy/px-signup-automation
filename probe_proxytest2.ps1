$ErrorActionPreference = 'SilentlyContinue'
$lines = Get-Content 'C:\px-signup\proxy_vault.txt' | Where-Object { $_.Trim() -ne '' }
$l = $lines[0].Trim()
"line0 host=" + (($l -split '@')[-1])
$code = & curl.exe -s -o NUL -w "%{http_code}" -x $l --max-time 30 'https://www.roblox.com/'
"roblox_via_pool=" + $code
$code2 = & curl.exe -s -o NUL -w "%{http_code}" -x $l --max-time 30 'https://auth.roblox.com/v2/login'
"auth_via_pool=" + $code2
"--- proxy_up.py tail ---"
Get-Content 'C:\px-signup\proxy_up.py' -Tail 25 | ForEach-Object { "  " + $_ }
