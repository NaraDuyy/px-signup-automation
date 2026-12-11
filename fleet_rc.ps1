"--- fleet tail ---"
Get-Content 'C:\px-signup\fleet.out' -Tail 4
$o = 0; $f = 0; $tabs = 0
Get-ChildItem 'C:\px-signup\batch_180*.log' -ErrorAction SilentlyContinue | ForEach-Object {
    $t = Get-Content $_.FullName -Raw
    if ($t) {
        $o += ([regex]::Matches($t, 'rc=0')).Count
        $f += ([regex]::Matches($t, 'rc=[1-9]')).Count
        $tabs++
    }
}
"ok=$o fail=$f logs=$tabs"
"--- per port ---"
Get-ChildItem 'C:\px-signup\batch_180*.log' -ErrorAction SilentlyContinue | ForEach-Object {
    $t = Get-Content $_.FullName -Raw
    $a = ([regex]::Matches($t, 'rc=0')).Count
    $b = ([regex]::Matches($t, 'rc=[1-9]')).Count
    if ($a + $b -gt 0) { "$($_.Name) ok=$a fail=$b" }
}
"--- devices ---"
(& 'C:\LDPlayer\LDPlayer9\adb.exe' devices | Measure-Object).Count
