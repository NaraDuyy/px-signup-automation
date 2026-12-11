$ErrorActionPreference = 'SilentlyContinue'
"--- dns ---"
(nslookup www.roblox.com 2>&1 | Select-Object -First 8) | ForEach-Object { "  " + $_ }
"--- direct curl -4 (stderr captured) ---"
& curl.exe -4 -v -o NUL --max-time 20 'https://www.roblox.com/' 2> 'C:\px-signup\curl_direct.err' | Out-Null
(Get-Content 'C:\px-signup\curl_direct.err' | Select-Object -First 14) | ForEach-Object { "  " + ($_ -replace '//[^@/\s]+@','//***:***@') }
"--- via pool (stderr captured) ---"
$lines = Get-Content 'C:\px-signup\proxy_vault.txt' | Where-Object { $_.Trim() -ne '' }
$l = $lines[0].Trim()
& curl.exe -v -o NUL -x $l --max-time 25 'https://api.ipify.org' 2> 'C:\px-signup\curl_pool.err' | Out-Null
(Get-Content 'C:\px-signup\curl_pool.err' | Select-Object -First 16) | ForEach-Object { "  " + ($_ -replace '//[^@/\s]+@','//***:***@') }
