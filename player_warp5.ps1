$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pg5.txt'
$lines = @()
$warp = 'C:\Program Files\Cloudflare\Cloudflare WARP\warp-cli.exe'
if (Test-Path $warp) {
    & $warp disconnect 2>&1 | ForEach-Object { $lines += "warp: " + $_ }
    Start-Sleep -Seconds 3
    & $warp status 2>&1 | ForEach-Object { $lines += "warp_status: " + $_ }
}
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 3
$v = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\Versions') -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "version_dir=" + $v.Name
Start-Process -FilePath (Join-Path $v.FullName 'RobloxPlayerBeta.exe')
Start-Sleep -Seconds 40
$f = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "logfile=" + $f.Name
$tail = Get-Content $f.FullName -Tail 300
$lines += "status200=" + @($tail | Select-String -Pattern 'status:200').Count
$lines += "status401=" + @($tail | Select-String -Pattern 'status:401').Count
$lines += "status403=" + @($tail | Select-String -Pattern 'status:403').Count
$lines += "timeouts=" + @($tail | Select-String -Pattern 'Connection timed out').Count
$lines += "challenge=" + @($tail | Select-String -Pattern 'challenge').Count
$lines += "--- sample http lines ---"
$lines += ($tail | Select-String -Pattern 'HttpResponse|TurnApiClient|signup' | Select-Object -Last 8 | ForEach-Object { $t = $_.Line.Trim(); if ($t.Length -gt 150) { $t = $t.Substring(0,150) }; $t })
$lines | Out-File $out -Encoding ascii
