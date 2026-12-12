$ErrorActionPreference = 'Continue'
$bin = 'C:\agent-work\bin'
$ws = Join-Path $bin 'wstunnel.exe'
$cf = Join-Path $bin 'cloudflared.exe'

"--- restrict flag ---"
(& $ws server --help 2>&1) | Select-String 'restrict' | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }

# clear old runs
Get-Process wstunnel, cloudflared -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 1

# 1) websocket -> tcp bridge, restricted to the local sshd only
$args = @('server', '--restrict-to', 'localhost:22', '--no-color', 'ws://127.0.0.1:8080')
$w = Start-Process -FilePath $ws -ArgumentList $args -RedirectStandardOutput "$bin\ws.out" `
      -RedirectStandardError "$bin\ws.err" -WindowStyle Hidden -PassThru
"wstunnel_pid=" + $w.Id
Start-Sleep -Seconds 3

# 2) public HTTPS front for it (quick tunnel, no account)
$c = Start-Process -FilePath $cf -ArgumentList @('tunnel', '--no-autoupdate', '--url', 'http://127.0.0.1:8080') `
      -RedirectStandardOutput "$bin\cf.out" -RedirectStandardError "$bin\cf.err" -WindowStyle Hidden -PassThru
"cloudflared_pid=" + $c.Id

$url = $null
for ($i = 0; $i -lt 20; $i++) {
    Start-Sleep -Seconds 2
    $m = Select-String -Path "$bin\cf.err", "$bin\cf.out" -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' -ErrorAction SilentlyContinue |
         Select-Object -First 1
    if ($m) { $url = [regex]::Match($m.Line, 'https://[a-z0-9-]+\.trycloudflare\.com').Value; break }
}
"tunnel_url=$url"
"ws_alive=" + (-not $w.HasExited) + "  cf_alive=" + (-not $c.HasExited)
"--- wstunnel err ---"
Get-Content "$bin\ws.err" -ErrorAction SilentlyContinue | Select-Object -Last 5
"--- cloudflared err tail ---"
Get-Content "$bin\cf.err" -ErrorAction SilentlyContinue | Select-Object -Last 6
