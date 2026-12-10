$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\prep2.txt'
$lines = @()
Get-Process python -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*Python313*' } | ForEach-Object {
    $cl = (Get-CimInstance Win32_Process -Filter ("ProcessId=" + $_.Id)).CommandLine
    if ($cl -match 'proxy_fwd') { Stop-Process -Id $_.Id -Force }
}
Start-Sleep -Seconds 1
$py = 'C:\Program Files\Python313\python.exe'
$fwd = Start-Process -FilePath $py -ArgumentList 'C:\px-signup\proxy_fwd2.py' -WindowStyle Hidden -PassThru
$lines += "fwd_pid=" + $fwd.Id
Start-Sleep -Seconds 3
try {
    $r = & curl.exe -s -o NUL -w "%{http_code}" -x http://127.0.0.1:8888 https://www.roblox.com/ 2>&1
    $lines += "fwd_code=" + $r
} catch { $lines += "fwd_err=" + $_.Exception.Message }
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 4
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
if (-not (Test-Path $exe)) { $exe = 'C:\Program Files\Roblox\Versions\version-70bb79661b974de9\RobloxPlayerBeta.exe' }
$p = Start-Process -FilePath $exe -PassThru
$lines += "app_pid=" + $p.Id + " exe=" + $exe
Start-Sleep -Seconds 45
$lines += "running=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$lines += "log:" + (Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1).Name
$lines | Out-File $out -Encoding ascii
