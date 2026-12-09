$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pg6.txt'
$lines = @()
function Masked([string]$u) { if (-not $u) { return '' }; try { $x = [Uri]$u } catch { return 'unparsable' }; $h = $x.Host; $p = $x.Port; $hasCred = $x.UserInfo.Length -gt 0; return $x.Scheme + '://' + ($(if ($hasCred) { '***:***@' } else { '' })) + $h + ':' + $p }

$direct = $null
try {
    $r = Invoke-WebRequest -Uri 'https://www.roblox.com/' -UseBasicParsing -TimeoutSec 15
    $direct = 'status=' + [int]$r.StatusCode + ' bytes=' + $r.RawContentLength
} catch {
    $direct = 'ERR ' + $_.Exception.Message
}
$lines += "direct: " + $direct

$pl = Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim().Length -gt 10 } | Select-Object -First 1
$line = $pl.Trim()
$lines += "proxy_line: " + (Masked $line)
$via = $null
try {
    $r2 = Invoke-WebRequest -Uri 'https://www.roblox.com/' -Proxy $line -UseBasicParsing -TimeoutSec 25
    $via = 'status=' + [int]$r2.StatusCode + ' bytes=' + $r2.RawContentLength
} catch {
    $via = 'ERR ' + $_.Exception.Message
}
$lines += "via_proxy: " + $via

# launch the Player with libcurl proxy env vars so its own HTTP goes out through the pool
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 3
$env:HTTP_PROXY = $line
$env:HTTPS_PROXY = $line
$env:ALL_PROXY = $line
$v = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\Versions') -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Start-Process -FilePath (Join-Path $v.FullName 'RobloxPlayerBeta.exe')
Start-Sleep -Seconds 45
$f = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "logfile=" + $f.Name
$tail = Get-Content $f.FullName -Tail 300
$lines += "status200=" + @($tail | Select-String -Pattern 'status:200').Count
$lines += "status401=" + @($tail | Select-String -Pattern 'status:401').Count
$lines += "timeouts=" + @($tail | Select-String -Pattern 'Connection timed out').Count
$lines += "challenge=" + @($tail | Select-String -Pattern 'challenge').Count
$lines | Out-File $out -Encoding ascii
