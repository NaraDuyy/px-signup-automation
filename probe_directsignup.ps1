$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell settings put global http_proxy ':0') | Out-Null
"device_proxy_now=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"--- control: same signup direct (no proxy) ---"
$jar2 = 'C:\px-signup\dir_jar.txt'
Remove-Item $jar2 -ErrorAction SilentlyContinue
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
$hdr = & curl.exe -s -D - -o NUL --max-time 25 -c $jar2 -b $jar2 -H ("User-Agent: " + $ua) -H 'Origin: https://www.roblox.com' -H 'Referer: https://www.roblox.com/' -H 'Content-Type: application/json' -X POST 'https://auth.roblox.com/v2/signup' --data '{"username":"x","password":"y"}' 2>$null
$tok = (($hdr | Select-String -Pattern '^x-csrf-token:' | Select-Object -First 1) -join '')
if ($tok -match ':\s*(\S+)') {
    $t = $Matches[1]
    $u2 = 'dr' + (-join ((48..57) | Get-Random -Count 9 | ForEach-Object { [char]$_ }))
    $body = '{"username":"' + $u2 + '","password":"Zx12345678!q","birthday":"2000-01-01T00:00:00.000Z","gender":2,"isTosAgreed":true}'
    $r = & curl.exe -s -w " HTTPCODE:%{http_code}" --max-time 30 -c $jar2 -b $jar2 -H ("User-Agent: " + $ua) -H 'Origin: https://www.roblox.com' -H 'Referer: https://www.roblox.com/' -H 'Content-Type: application/json' -H ("X-CSRF-TOKEN: " + $t) -X POST 'https://auth.roblox.com/v2/signup' --data $body 2>$null
    "direct user=$u2 resp=" + (($r -join ' ').Substring(0, [Math]::Min(300, ($r -join ' ').Length)))
} else { "direct: no csrf (host may not reach auth.roblox.com)" }
