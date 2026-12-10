$out = 'C:\px-signup\cdparg.txt'
$lines = @()
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 6
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -ArgumentList '--remote-debugging-port=9333','--remote-allow-origins=*' -PassThru
$lines += "pid=" + $p.Id
Start-Sleep -Seconds 35
$ports = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 9330 -and $_.LocalPort -le 9340 } | ForEach-Object { $_.LocalPort })
$lines += "ports_933x=" + ($ports -join ',')
foreach ($pt in @(9333, 9334, 9222)) {
    try {
        $r = Invoke-WebRequest -Uri ("http://127.0.0.1:$pt/json/version") -TimeoutSec 4 -UseBasicParsing
        $lines += ("cdp " + $pt + " -> " + $r.StatusCode + " " + $r.Content.Substring(0, [Math]::Min(120, $r.Content.Length)))
    } catch {
        $lines += ("cdp " + $pt + " -> ERR " + $_.Exception.Message)
    }
}
$lines += "--- webview2 processes ---"
$lines += @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$lines | Out-File $out -Encoding ascii
