param([int]$Every = 1)
# Set PROFILE_WIPE_EVERY in the launcher, restart, and prove the profile really
# is rebuilt between attempts (creation time must be newer than the last start).
$ErrorActionPreference = "SilentlyContinue"
$bat = 'C:\px-signup\cdp_loop.bat'
$txt = Get-Content $bat -Raw
if ($txt -match 'PROFILE_WIPE_EVERY=\d+') {
    $new = $txt -replace 'PROFILE_WIPE_EVERY=\d+', "PROFILE_WIPE_EVERY=$Every"
} else {
    $new = $txt -replace '(set PX_NO_MINT=1)', "`$1`r`nset PROFILE_WIPE_EVERY=$Every"
}
Set-Content $bat -Value $new -Encoding ASCII -NoNewline
"launcher: " + ((Select-String -Path $bat -Pattern 'PROFILE_WIPE_EVERY=\d+').Line)

& powershell -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\restart_fleet.ps1'
"restarted at " + (Get-Date).ToString("HH:mm:ss")

Start-Sleep -Seconds 45
$p = Join-Path $env:TEMP 'wv2_live_03'
if (Test-Path $p) {
    "profile 03 created " + (Get-Item $p).CreationTime.ToString("HH:mm:ss") +
    "  cookies=" + (Test-Path (Join-Path $p 'EBWebView\Default\Network\Cookies'))
} else {
    "profile 03 absent right now (rebuilt on next attempt)"
}
