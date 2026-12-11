$ErrorActionPreference = 'SilentlyContinue'
$px = 'http://127.0.0.1:18080'
$jar = 'C:\px-signup\aw_jar.txt'
Remove-Item $jar -ErrorAction SilentlyContinue
$u = 'aw' + (-join ((48..57) | Get-Random -Count 9 | ForEach-Object { [char]$_ }))
$pw = 'Zx' + (-join ((48..57) | Get-Random -Count 9 | ForEach-Object { [char]$_ })) + '!q'
Set-Content -Path 'C:\px-signup\aw_creds.txt' -Value ($u + ':' + $pw) -Encoding ASCII
"user=$u"
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
"--- probe 1: csrf fetch via AW ---"
$hdr = & curl.exe -s -D - -o NUL --max-time 30 -x $px -c $jar -b $jar `
  -H ("User-Agent: " + $ua) -H 'Origin: https://www.roblox.com' -H 'Referer: https://www.roblox.com/' `
  -H 'Content-Type: application/json' -X POST 'https://auth.roblox.com/v2/signup' --data '{"username":"x","password":"y"}' 2>$null
$tok = ($hdr | Select-String -Pattern '^x-csrf-token:' | Select-Object -First 1) -join ''
"csrf_line=[" + $tok.Trim() + "]"
$status1 = ($hdr | Select-String -Pattern '^HTTP/' | Select-Object -Last 1) -join ''
"status1=[" + $status1.Trim() + "]"
if ($tok -match ':\s*(\S+)') {
    $t = $Matches[1]
    "--- probe 2: real signup via AW ---"
    $body = '{"username":"' + $u + '","password":"' + $pw + '","birthday":"2000-01-01T00:00:00.000Z","gender":2,"isTosAgreed":true}'
    $resp = & curl.exe -s -w "`nHTTPCODE:%{http_code}" --max-time 40 -x $px -c $jar -b $jar `
      -H ("User-Agent: " + $ua) -H 'Origin: https://www.roblox.com' -H 'Referer: https://www.roblox.com/' `
      -H 'Content-Type: application/json' -H ("X-CSRF-TOKEN: " + $t) `
      -X POST 'https://auth.roblox.com/v2/signup' --data $body 2>$null
    $resp | ForEach-Object { "  " + $_.Substring(0, [Math]::Min(400, $_.Length)) }
} else {
    "no csrf token returned"
}
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 6 | ForEach-Object { "  " + $_ }
