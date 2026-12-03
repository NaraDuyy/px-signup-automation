$log = 'C:\px-signup\cdp_live.log'
'--- host lifecycle / errors in last 400 lines ---'
Get-Content $log -Tail 400 |
    Where-Object { $_ -match 'host|cdp|dead|Traceback|refused|timeout|exceeded' } |
    Select-Object -Last 12 |
    ForEach-Object { $_.Trim() }
'--- counts ---'
"host_gone_lines=" + @(Get-Content $log -Tail 400 | Where-Object { $_ -match 'host_gone' }).Count
"cdp_dead_lines=" + @(Get-Content $log -Tail 400 | Where-Object { $_ -match 'cdp_dead' }).Count
'--- distinct slots in last 400 ---'
$s = @()
foreach ($l in (Get-Content $log -Tail 400)) { if ($l -match 'w(\d+):') { $s += [int]$Matches[1] } }
"distinct_slots=" + @($s | Sort-Object -Unique).Count
