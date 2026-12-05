param([int]$Ads = 1)
$bat = "C:\px-signup\cdp_loop.bat"
$txt = Get-Content $bat -Raw
if ($txt -match "(?m)^set BLOCK_ADS=") {
    $txt = $txt -replace "(?m)^set BLOCK_ADS=\d+", "set BLOCK_ADS=$Ads"
} else {
    $txt = $txt -replace "(?m)^(@echo off\r?\n)", "`$1set BLOCK_ADS=$Ads`r`n"
}
Set-Content -Path $bat -Value $txt -NoNewline
Write-Output "launcher: BLOCK_ADS=$Ads"
Select-String -Path $bat -Pattern "BLOCK_ADS|WV2_CLEAR_CACHE" | ForEach-Object { "  " + $_.Line.Trim() }
powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\restart_fleet.ps1
Start-Sleep 45
Write-Output "restart done; python procs: $((Get-Process python -ErrorAction SilentlyContinue).Count)"
