$d = Join-Path $env:TEMP 'wv2_live_03\EBWebView\Default'
"profile: $d"
foreach ($sub in 'Network', 'Local Storage', 'Session Storage', 'IndexedDB') {
    $p = Join-Path $d $sub
    if (Test-Path $p) {
        $f = Get-ChildItem $p -Recurse -File -ErrorAction SilentlyContinue
        "{0,-16} files={1,-4} MB={2}" -f $sub, $f.Count, [math]::Round(($f | Measure-Object Length -Sum).Sum / 1MB, 2)
    } else { "{0,-16} absent" -f $sub }
}
$ck = Join-Path $d 'Network\Cookies'
if (Test-Path $ck) {
    $i = Get-Item $ck
    "Cookies db       {0} KB  last write {1}" -f [math]::Round($i.Length / 1KB), $i.LastWriteTime.ToString('HH:mm:ss')
}
