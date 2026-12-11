$ErrorActionPreference = 'SilentlyContinue'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
$h = (& curl.exe -s -I -L --max-time 40 -A $ua -e 'https://apkpure.com/' 'https://d.apkpure.com/b/APK/com.roblox.client?version=latest' 2>$null) -join "`n"
$h -split "`n" | Where-Object { $_ -match '^(HTTP/|location:|content-length:|content-type:)' } | ForEach-Object { "  " + $_.Trim() }
