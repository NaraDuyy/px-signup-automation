param([int]$Win = 12)
$bat = "C:\px-signup\cdp_loop.bat"
$txt = Get-Content $bat -Raw
$txt = $txt -replace "--windows\s+\d+", "--windows $Win"
Set-Content -Path $bat -Value $txt -NoNewline
Select-String -Path $bat -Pattern "--windows|RESIDENTIAL_ONLY" | ForEach-Object { "  " + $_.Line.Trim() }
& powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\clean_restart.ps1
