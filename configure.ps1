param(
    [string]$Provider = "vaultproxies",
    [int]$Win = 36,
    [int]$Deadline = 120
)
# One launcher edit for pool provider, window count and deadline, then a
# verified stop/start (a blind sleep leaves zombies that hang WebView2 init).
$bat = "C:\px-signup\cdp_loop.bat"
$txt = Get-Content $bat -Raw

if ($txt -match "(?m)^set POOL_PROVIDER=") {
    $txt = $txt -replace "(?m)^set POOL_PROVIDER=\S*", "set POOL_PROVIDER=$Provider"
} else {
    $txt = $txt -replace "(?m)^(@echo off\r?\n)", "`$1set POOL_PROVIDER=$Provider`r`n"
}
if ($txt -match "(?m)^set RESIDENTIAL_ONLY=") {
    $txt = $txt -replace "(?m)^set RESIDENTIAL_ONLY=\d+", "set RESIDENTIAL_ONLY=0"
}
if ($txt -match "(?m)^set ATTEMPT_DEADLINE=") {
    $txt = $txt -replace "(?m)^set ATTEMPT_DEADLINE=\d+", "set ATTEMPT_DEADLINE=$Deadline"
} else {
    $txt = $txt -replace "(?m)^(@echo off\r?\n)", "`$1set ATTEMPT_DEADLINE=$Deadline`r`n"
}
$txt = $txt -replace "--windows\s+\d+", "--windows $Win"
Set-Content -Path $bat -Value $txt -NoNewline

Select-String -Path $bat -Pattern "POOL_PROVIDER|RESIDENTIAL_ONLY|--windows|ATTEMPT_DEADLINE" |
    ForEach-Object { "  " + $_.Line.Trim() }
& powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\clean_restart.ps1
