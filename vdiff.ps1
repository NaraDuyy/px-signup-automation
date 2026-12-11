foreach ($i in 2, 20) {
    "--- idx$i files ---"
    Get-ChildItem "C:\LDPlayer\LDPlayer9\vms\leidian$i" -File -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length)" }
    Get-ChildItem "C:\LDPlayer\LDPlayer9\vms\leidian$i" -Directory -ErrorAction SilentlyContinue | ForEach-Object { "DIR $($_.Name)" }
}
"--- vbox diff (normalized) ---"
$a = (Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian2\leidian.vbox' -Raw) -replace 'leidian2', 'leidianX' -replace '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', 'UUID'
$b = (Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian20\leidian.vbox' -Raw) -replace 'leidian20', 'leidianX' -replace '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', 'UUID'
if ($a -eq $b) { "vbox_identical_after_norm" } else {
    $la = $a -split "`n"; $lb = $b -split "`n"
    "lines $($la.Count) vs $($lb.Count)"
    for ($k = 0; $k -lt [Math]::Min($la.Count, $lb.Count); $k++) {
        if ($la[$k] -ne $lb[$k]) { "L$k A: $($la[$k].Trim())"; "L$k B: $($lb[$k].Trim())" }
    }
}
