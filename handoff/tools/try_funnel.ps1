$ErrorActionPreference = 'Continue'
"--- tailscale status ---"
& tailscale status --json 2>$null | & 'C:\Program Files\Python313\python.exe' -c "import sys,json; d=json.load(sys.stdin); print('self:', d['Self']['DNSName']); print('online:', d['Self']['Online']); print('funnel_attr:', d['Self'].get('CapMap',{}).keys() if d['Self'].get('CapMap') else 'none')"
"--- https cert capability ---"
& tailscale cert --help 2>&1 | Select-Object -First 3
"--- try funnel on 8080 ---"
& tailscale funnel --bg 8080 2>&1 | Select-Object -First 6
"--- funnel status ---"
& tailscale funnel status 2>&1 | Select-Object -First 8
"--- retry cloudflared quick tunnel (429 may be transient) ---"
foreach ($try in 1..3) {
    Start-Sleep -Seconds 5
    $p = Start-Process -FilePath 'C:\agent-work\bin\cloudflared.exe' -ArgumentList @('tunnel','--no-autoupdate','--url','http://127.0.0.1:8080') `
         -RedirectStandardError "C:\agent-work\bin\cf_$try.err" -RedirectStandardOutput "C:\agent-work\bin\cf_$try.out" -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 12
    $hit = Select-String -Path "C:\agent-work\bin\cf_$try.err","C:\agent-work\bin\cf_$try.out" -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hit) { "  try${try} URL: " + [regex]::Match($hit.Line,'https://[a-z0-9-]+\.trycloudflare\.com').Value; break }
    "  try${try}: " + ((Get-Content "C:\agent-work\bin\cf_$try.err" -ErrorAction SilentlyContinue | Select-Object -Last 1))
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
