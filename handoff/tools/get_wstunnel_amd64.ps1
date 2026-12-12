$ErrorActionPreference = 'Continue'
$dst = 'C:\agent-work\bin'
& curl.exe -sL --noproxy '*' --ssl-no-revoke --max-time 180 -o "$dst\wstunnel_amd64.tar.gz" `
  'https://github.com/erebe/wstunnel/releases/download/v11.1.0/wstunnel_11.1.0_windows_amd64.tar.gz'
"tar_bytes=" + (Get-Item "$dst\wstunnel_amd64.tar.gz").Length
& tar.exe -xzf "$dst\wstunnel_amd64.tar.gz" -C $dst 2>&1 | Select-Object -First 3
Get-ChildItem $dst | ForEach-Object { "  " + $_.Name + "  " + $_.Length }
"--- version ---"
& "$dst\wstunnel.exe" --version 2>&1 | Select-Object -First 2
