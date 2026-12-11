$ErrorActionPreference = 'SilentlyContinue'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36'
"--- range probe ---"
& cmd.exe /c ("curl.exe -sS --ssl-no-revoke -A `"" + $ua + "`" -e https://apkpure.com/ -r 0-2000 -o NUL -w `"code=%{http_code}`" --max-time 25 `"https://d.apkpure.com/b/APK/com.roblox.client?version=latest`" 2>&1")
"--- direct download ---"
$out = 'C:\px-signup\roblox2.apk'
Remove-Item $out -ErrorAction SilentlyContinue
$r = & cmd.exe /c ("curl.exe -L -sS --ssl-no-revoke -A `"" + $ua + "`" -e https://apkpure.com/ -o `"" + $out + "`" -w `"code=%{http_code} size=%{size_download} speed=%{speed_download}`" --max-time 480 `"https://d.apkpure.com/b/APK/com.roblox.client?version=latest`" 2>&1")
"result=" + $r
"bytes=" + (Get-Item $out).Length
