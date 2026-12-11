$ErrorActionPreference = 'SilentlyContinue'
$px = 'http://127.0.0.1:18080'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
"--- direct host (control) ---"
$d1 = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 15 -A $ua 'https://d.apkpure.com/b/APK/com.roblox.client?version=latest' 2>$null) -join ''
"  direct=$d1"
"--- via relay ---"
$h = (& curl.exe -s -I --max-time 25 -x $px -A $ua -e 'https://apkpure.com/' 'https://d.apkpure.com/b/APK/com.roblox.client?version=latest' 2>$null) -join "`n"
($h -split "`n" | Select-Object -First 8) | ForEach-Object { "  " + $_.Trim() }
"--- range fetch test via relay ---"
Remove-Item 'C:\px-signup\apk_head.bin' -ErrorAction SilentlyContinue
$rc = (& curl.exe -s -o 'C:\px-signup\apk_head.bin' -w '%{http_code} %{size_download}' --max-time 40 -x $px -A $ua -e 'https://apkpure.com/' -r 0-2047 'https://d.apkpure.com/b/APK/com.roblox.client?version=latest' 2>$null) -join ''
"  range=$rc"
if (Test-Path 'C:\px-signup\apk_head.bin') { "  head_bytes=" + (Get-Item 'C:\px-signup\apk_head.bin').Length }
"--- relay tail ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
