$csv = 'C:\px-signup\farm_loop.csv'
if (-not (Test-Path $csv)) { 'no csv yet'; exit }
$rows = Import-Csv $csv
$done = $rows | Where-Object { $_.status -in @('VERIFIED','CREATED_UNVERIFIED','FAIL','RELAY_FAIL') }
$ver = @($done | Where-Object { $_.status -eq 'VERIFIED' })
$cu  = @($done | Where-Object { $_.status -eq 'CREATED_UNVERIFIED' })
$fail = @($done | Where-Object { $_.status -in @('FAIL','RELAY_FAIL') })
$first = ($rows | Select-Object -First 1).ts
$t0 = [datetime]::ParseExact($first, 'yyyy-MM-dd HH:mm:ss', $null)
$mins = ((Get-Date) - $t0).TotalMinutes
"started   : $first"
"elapsed   : {0:N1} min" -f $mins
"attempts  : $($done.Count)"
"verified  : $($ver.Count)"
"unverified: $($cu.Count)"
"failed    : $($fail.Count)"
if ($mins -gt 0) {
    "rate/hr   : attempts {0:N1} | verified {1:N1} | accounts(incl unverified) {2:N1}" -f (($done.Count / $mins) * 60), (($ver.Count / $mins) * 60), ((($ver.Count + $cu.Count) / $mins) * 60)
}
$recent = $rows | Where-Object { $_.ts -and ([datetime]::ParseExact($_.ts, 'yyyy-MM-dd HH:mm:ss', $null) -gt (Get-Date).AddMinutes(-30)) }
$rd = @($recent | Where-Object { $_.status -in @('VERIFIED','CREATED_UNVERIFIED','FAIL','RELAY_FAIL') })
if ($rd.Count -gt 0) { "last30min : $($rd.Count) attempts, $(@($rd | Where-Object {$_.status -eq 'VERIFIED'}).Count) verified" }
'--- per slot ---'
$rows | Where-Object { $_.status -in @('VERIFIED','CREATED_UNVERIFIED','FAIL','RELAY_FAIL') } | Group-Object slot | ForEach-Object {
    $v = @($_.Group | Where-Object { $_.status -eq 'VERIFIED' }).Count
    "slot $($_.Name): $($_.Count) attempts, $v verified"
}
'--- last 8 rows ---'
($rows | Select-Object -Last 8 | ForEach-Object { $_.ts + ' ' + $_.name + ' ' + $_.status + ' ' + $_.note }) -join "`n"
