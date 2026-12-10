$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\q1.txt'
$l = @()
$l += "xna_count=" + @(Get-PnpDevice -Class XnaComposite -ErrorAction SilentlyContinue).Count
$l += "py_count=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$l += "roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$l += "port8888=" + (Test-NetConnection -ComputerName 127.0.0.1 -Port 8888 -InformationLevel Quiet -WarningAction SilentlyContinue)
if (-not (Test-NetConnection -ComputerName 127.0.0.1 -Port 8888 -InformationLevel Quiet -WarningAction SilentlyContinue)) {
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\proxy_fwd3.py' -WindowStyle Hidden
    Start-Sleep -Seconds 6
    $l += "fwd_started=" + (Test-NetConnection -ComputerName 127.0.0.1 -Port 8888 -InformationLevel Quiet -WarningAction SilentlyContinue)
}
$l += "winhttp=" + (netsh winhttp show proxy | Select-String -Pattern '127.0.0.1' | ForEach-Object { $_.ToString().Trim() })
$l += "cdn=" + (& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\probe_cdn.py' 2>&1 | Select-Object -Last 3)
$l | Out-File $out -Encoding ascii
