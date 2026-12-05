param([int]$On = 1)
$bat = "C:\px-signup\cdp_loop.bat"
$txt = Get-Content $bat -Raw
if ($txt -match "(?m)^set RESIDENTIAL_ONLY=") {
    $txt = $txt -replace "(?m)^set RESIDENTIAL_ONLY=\d+", "set RESIDENTIAL_ONLY=$On"
} else {
    $txt = $txt -replace "(?m)^(@echo off\r?\n)", "`$1set RESIDENTIAL_ONLY=$On`r`n"
}
Set-Content -Path $bat -Value $txt -NoNewline
Write-Output "launcher: RESIDENTIAL_ONLY=$On"
Select-String -Path $bat -Pattern "RESIDENTIAL_ONLY|BLOCK_ADS|WV2_CLEAR_CACHE" | ForEach-Object { "  " + $_.Line.Trim() }
powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\restart_fleet.ps1
Start-Sleep 40
Write-Output ("py=" + (Get-Process python -ErrorAction SilentlyContinue).Count + " wv2=" + (Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count)
