$out = 'C:\px-signup\geo12.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$ld = Get-ChildItem 'C:\LDPlayer\LDPlayer9\log' -Recurse -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 2
foreach ($f in $ld) { A ('log=' + $f.FullName + ' ' + $f.Length + 'B ' + $f.LastWriteTime.ToString('HH:mm:ss')); A (((Get-Content $f.FullName -Tail 12 -ErrorAction SilentlyContinue)) -join "`r`n") }
A '--- services ---'
A (((Get-Service | Where-Object { $_.Name -match 'ld|vbox' } | ForEach-Object { $_.Name + '=' + $_.Status }) -join ' ; '))
A ('procs=' + (((Get-Process | Where-Object { $_.ProcessName -match 'ld|dnplayer|vbox' } | ForEach-Object { $_.ProcessName + ':' + $_.Id }) -join ' ; ')))
(Get-Content $out -Raw)
