Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
$u = 'https://downloads.cloudflareclient.com/v1/download/windows/ga'
$o = 'C:\px-signup\CloudflareWARP.exe'
try {
    (New-Object Net.WebClient).DownloadFile($u, $o)
    "downloaded " + [Math]::Round((Get-Item $o).Length / 1MB, 1) + " MB"
} catch {
    "dl_fail " + $_.Exception.Message
    exit 1
}
Start-Process -FilePath $o -ArgumentList '/quiet' -Wait -ErrorAction SilentlyContinue
Start-Sleep -Seconds 30
$cli = 'C:\Program Files\Cloudflare\Cloudflare WARP\warp-cli.exe'
if (Test-Path $cli) { "cli=ok" } else { "cli=missing"; exit 1 }
& $cli --accept-tos registration new 2>&1 | Select-Object -First 2
& $cli mode proxy 2>&1 | Select-Object -First 1
& $cli connect 2>&1 | Select-Object -First 1
Start-Sleep -Seconds 12
& $cli status 2>&1 | Select-Object -First 2
"port40000=" + (@(Get-NetTCPConnection -LocalPort 40000 -State Listen -ErrorAction SilentlyContinue).Count)
