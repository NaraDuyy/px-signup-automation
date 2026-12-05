$files = Get-ChildItem 'C:\px-signup\live_*_drv.log' -ErrorAction SilentlyContinue
$n = 0
foreach ($f in $files) {
    $t = Get-Content $f.FullName -Raw -ErrorAction SilentlyContinue
    if ($t -match 'Traceback') {
        $n++
        if ($n -le 3) {
            "=== " + $f.Name
            ($t -split "`n" | Where-Object { $_ -match 'Error|Traceback|line \d+|raise|Exception' } | Select-Object -First 6) -join "`n"
        }
    }
}
"logs_with_traceback=$n"
