$lines = Get-Content 'C:\px-signup\cdp_live.log' -Tail 400
$slots = @()
foreach ($l in $lines) {
    if ($l -match 'w(\d+):') { $slots += [int]$Matches[1] }
}
$u = $slots | Sort-Object -Unique
"distinct_slots_in_last400=" + $u.Count
"min=" + ($u | Measure-Object -Minimum).Minimum + " max=" + ($u | Measure-Object -Maximum).Maximum
$missing = 0..51 | Where-Object { $u -notcontains $_ }
"missing_count=" + @($missing).Count
"missing=" + (($missing | ForEach-Object { "w$_" }) -join ' ')
