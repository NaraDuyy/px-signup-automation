$rows = @()
foreach ($f in 'C:\px-signup\batch_18080.log', 'C:\px-signup\batch_18081.log') {
    $cur = $null
    foreach ($ln in (Get-Content $f)) {
        if ($ln -match 'start \d+/\d+ u=(\S+)') { $cur = $matches[1] }
        elseif ($ln -match 'done \d+ rc=(\d+)') { $rows += [pscustomobject]@{ user = $cur; rc = [int]$matches[1] } }
    }
}
"total_attempts=" + $rows.Count
"created=" + (($rows | Where-Object { $_.rc -eq 0 }).Count)
"failed=" + (($rows | Where-Object { $_.rc -ne 0 }).Count)
"users_ok=" + ((($rows | Where-Object { $_.rc -eq 0 }).user) -join ',')
"cookie_lines=" + ((Get-Content 'C:\px-signup\ld_cookies.txt' | Measure-Object).Count)
