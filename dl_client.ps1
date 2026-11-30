$ErrorActionPreference = "Stop"
$src = Get-Content "C:\px-signup\vp_refill.py" -Raw
$host_ = [regex]::Match($src, '^HOST = "(.*)"', 'Multiline').Groups[1].Value
$port_ = [regex]::Match($src, '^PORT = int\("(\d+)"\)', 'Multiline').Groups[1].Value
$user_ = [regex]::Match($src, '^USER = "(.*)"', 'Multiline').Groups[1].Value
$pwd_  = [regex]::Match($src, '^PWD = "(.*)"', 'Multiline').Groups[1].Value
$proxy = "http://$user_-geo-us-sess-dl9-life-600:$pwd_@${host_}:$port_"
$ver = (Invoke-RestMethod "https://clientsettingscdn.roblox.com/v2/client-version/WindowsPlayer").clientVersionUpload
"version=" + $ver
$zip = "C:\px-signup\rbxplayer.zip"
curl.exe -s -x $proxy -A "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/141.0.0.0 Safari/537.36" -o $zip "https://setup.rbxcdn.com/$ver-RobloxPlayer.zip"
"zip_bytes=" + (Get-Item $zip).Length
