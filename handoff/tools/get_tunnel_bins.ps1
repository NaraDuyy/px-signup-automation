$ErrorActionPreference = 'Continue'
$dst = 'C:\agent-work\bin'
New-Item -ItemType Directory -Force $dst | Out-Null

# cloudflared (no account needed for a quick tunnel)
$cf = Join-Path $dst 'cloudflared.exe'
if (-not (Test-Path $cf)) {
    & curl.exe -sL --max-time 180 -o $cf 'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe'
}
"cloudflared_bytes=" + (Get-Item $cf -ErrorAction SilentlyContinue).Length
& $cf --version 2>&1 | Select-Object -First 1

# wstunnel (websocket <-> tcp bridge; client runs on the agent side, no TUN needed)
$wz = Join-Path $dst 'wstunnel.zip'
if (-not (Test-Path $wz)) {
    & curl.exe -sL --max-time 180 -o $wz 'https://github.com/erebe/wstunnel/releases/latest/download/wstunnel_windows_x86_64.zip'
}
"wstunnel_zip_bytes=" + (Get-Item $wz -ErrorAction SilentlyContinue).Length
if ((Get-Item $wz -ErrorAction SilentlyContinue).Length -gt 100000) {
    Expand-Archive -Path $wz -DestinationPath $dst -Force
    Get-ChildItem $dst -Filter 'wstunnel*' | ForEach-Object { "  " + $_.Name + " " + $_.Length }
}
