$ErrorActionPreference = 'SilentlyContinue'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36'
$urls = @(
 'https://data.winudf.com/',
 'https://d.apkpure.net/b/APK/com.roblox.client?version=latest',
 'https://apk.support/download-app/com.roblox.client',
 'https://apkfab.com/roblox/com.roblox.client',
 'https://apkmonk.com/app/com.roblox.client/',
 'https://apkfollow.com/app/com.roblox.client/',
 'https://apkgk.com/com.roblox.client',
 'https://apksos.com/app/com.roblox.client',
 'https://apkdone.com/roblox/',
 'https://setup.rbxcdn.com/',
 'https://c3.rbxcdn.com/',
 'https://tr.rbxcdn.com/'
)
foreach ($u in $urls) {
    $r = & cmd.exe /c ("curl.exe -sS -o NUL -w `"code=%{http_code} size=%{size_download}`" --max-time 12 -A `"" + $ua + "`" `"" + $u + "`" 2>&1")
    "  " + $u + " -> " + $r
}
