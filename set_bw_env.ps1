# Add the bandwidth toggles to the launcher idempotently: strip any previous
# copies, then re-insert them right before the python launch line.
$p = 'C:\px-signup\cdp_loop.bat'
$want = @(
    'set WV2_CLEAR_CACHE=0',
    'set BLOCK_ADS=1',
    'set PROFILE_WIPE_EVERY=100'
)
$lines = Get-Content $p
$lines = $lines | Where-Object { $want -notcontains $_.Trim() }
$out = @()
$inserted = $false
foreach ($l in $lines) {
    if (-not $inserted -and $l -match 'run_cdp_live\.py') {
        $out += $want
        $inserted = $true
    }
    $out += $l
}
if (-not $inserted) { $out += $want }
Set-Content -Path $p -Value $out
'--- launcher now ---'
Get-Content $p | ForEach-Object { $_.Trim() } | Where-Object { $_ }
