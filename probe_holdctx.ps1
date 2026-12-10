$ErrorActionPreference = 'SilentlyContinue'
$all = Get-Content 'C:\px-signup\cdp_live.log'
$idx = @()
for ($i = 0; $i -lt $all.Count; $i++) { if ($all[$i] -match 'px_hold') { $idx += $i } }
"total_px_hold_result_lines=" + $idx.Count
if ($idx.Count -gt 0) {
    $last = $idx[-1]
    "--- context around the most recent one (line $last of $($all.Count)) ---"
    $all[([Math]::Max(0,$last-2))..([Math]::Min($all.Count-1,$last+4))]
}
