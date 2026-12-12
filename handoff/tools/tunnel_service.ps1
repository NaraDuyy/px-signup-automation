$ErrorActionPreference = 'Continue'
$bin = 'C:\agent-work\bin'

# kill leftovers
Get-Process wstunnel, cloudflared -ErrorAction SilentlyContinue | Stop-Process -Force
& schtasks /end /tn AgentWS   2>$null | Out-Null
& schtasks /end /tn AgentCF   2>$null | Out-Null

# 1) websocket -> sshd bridge, restricted to localhost:22
& schtasks /create /tn AgentWS /f /ru SYSTEM /rl HIGHEST /sc ONCE /st 00:00 `
  /tr "cmd /c `"$bin\wstunnel.exe`" server --restrict-to localhost:22 --no-color ws://127.0.0.1:8080 > `"$bin\ws.out`" 2>&1" | Out-Null
& schtasks /run /tn AgentWS | Out-Null
Start-Sleep -Seconds 3

# 2) public HTTPS front (quick tunnel, no account)
Remove-Item "$bin\cf.out","$bin\cf.err" -Force -ErrorAction SilentlyContinue
& schtasks /create /tn AgentCF /f /ru SYSTEM /rl HIGHEST /sc ONCE /st 00:00 `
  /tr "cmd /c `"$bin\cloudflared.exe`" tunnel --no-autoupdate --url http://127.0.0.1:8080 > `"$bin\cf.out`" 2>&1" | Out-Null
& schtasks /run /tn AgentCF | Out-Null

$url = $null
for ($i = 0; $i -lt 25; $i++) {
    Start-Sleep -Seconds 2
    $m = Select-String -Path "$bin\cf.out" -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($m) { $url = [regex]::Match($m.Line, 'https://[a-z0-9-]+\.trycloudflare\.com').Value; break }
}
"tunnel_url=$url"
"--- processes ---"
Get-Process wstunnel, cloudflared -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name + " pid=" + $_.Id }
"--- tail ---"
Get-Content "$bin\cf.out" -ErrorAction SilentlyContinue | Select-Object -Last 4
