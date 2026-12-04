# Insert/replace COOKIE_WAIT in the launcher. A success has its cookie within
# ~10s of the click (total attempt p90 = 43s), so 75s was ~5x the real envelope.
param([int]$Seconds = 30)
$p = 'C:\px-signup\cdp_loop.bat'
$lines = Get-Content $p | Where-Object { $_ -notmatch '^\s*set COOKIE_WAIT=' }
$out = @()
$done = $false
foreach ($l in $lines) {
    if (-not $done -and $l -match 'run_cdp_live\.py') {
        $out += "set COOKIE_WAIT=$Seconds"
        $done = $true
    }
    $out += $l
}
if (-not $done) { $out += "set COOKIE_WAIT=$Seconds" }
Set-Content -Path $p -Value $out
(Get-Content $p | Where-Object { $_ -match 'COOKIE_WAIT|run_cdp_live' }) -join "`n"
