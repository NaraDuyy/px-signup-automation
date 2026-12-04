# Insert/replace ATTEMPT_DEADLINE in the launcher.
# One cap for every failure kind, set from THIS host's created p99 x ~1.15.
param([int]$Seconds = 55)
$p = 'C:\px-signup\cdp_loop.bat'
$lines = Get-Content $p | Where-Object { $_ -notmatch '^\s*set ATTEMPT_DEADLINE=' }
$out = @()
$done = $false
foreach ($l in $lines) {
    if (-not $done -and $l -match 'run_cdp_live\.py') {
        $out += "set ATTEMPT_DEADLINE=$Seconds"
        $done = $true
    }
    $out += $l
}
if (-not $done) { $out += "set ATTEMPT_DEADLINE=$Seconds" }
Set-Content -Path $p -Value $out
(Get-Content $p | Where-Object { $_ -match 'ATTEMPT_DEADLINE|COOKIE_WAIT|run_cdp_live' }) -join "`n"
