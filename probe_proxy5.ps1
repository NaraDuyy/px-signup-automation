$ErrorActionPreference = 'SilentlyContinue'
$lines = Get-Content 'C:\px-signup\proxy_vault.txt' | Where-Object { $_.Trim() -ne '' }
$l = $lines[0].Trim()
$safe = $l -replace '//[^@/\s]+@','//***:***@'
"proxy=$safe"
"--- https CONNECT via pool ---"
& cmd.exe /c ("curl.exe -v -o NUL --max-time 25 -x `"" + $l + "`" https://api.ipify.org 2>&1") | Select-Object -First 20 | ForEach-Object { "  " + ($_ -replace '//[^@/\s]+@','//***:***@') }
"--- plain http via pool ---"
& cmd.exe /c ("curl.exe -sS -o NUL -w `"code=%{http_code}`" --max-time 25 -x `"" + $l + "`" http://example.com/ 2>&1") | ForEach-Object { "  " + ($_ -replace '//[^@/\s]+@','//***:***@') }
"--- socks5 via pool ---"
$socks = 'socks5h://' + ($l -replace '^https?://','')
& cmd.exe /c ("curl.exe -sS -o NUL -w `"code=%{http_code}`" --max-time 25 -x `"" + $socks + "`" https://api.ipify.org 2>&1") | ForEach-Object { "  " + ($_ -replace '//[^@/\s]+@','//***:***@') }
