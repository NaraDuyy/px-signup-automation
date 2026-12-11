$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- instance ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- hop1 ---"
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36'
$cj = 'C:\px-signup\apk_cj.txt'
$h1 = & curl.exe -s -A $ua -c $cj -o NUL -w "%{http_code}|%{redirect_url}" --noproxy '*' --max-time 60 "https://d.apkpure.com/b/APK/com.roblox.client?version=latest"
"hop1=$h1"
$url = ($h1 -split '\|')[1]
"url_len=" + $url.Length
"host=" + ([uri]$url).Host
"--- hop2 (follow) ---"
$res = & curl.exe -L -s -A $ua -b $cj -e 'https://apkpure.com/' -o 'C:\px-signup\roblox.apk' -w "%{http_code}|%{size_download}|%{url_effective}" --noproxy '*' --max-time 900 $url
"hop2=$res"
"file_mb=" + [math]::Round((Get-Item 'C:\px-signup\roblox.apk').Length/1MB,2)
"--- file head ---"
Format-Hex -Path 'C:\px-signup\roblox.apk' -Count 8 | Out-String
