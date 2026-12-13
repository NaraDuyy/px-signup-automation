$out = 'C:\px-signup\state3.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
$rec = 'C:\LDPlayer\LDPlayer9\vms\operationRecords'
if (Test-Path $rec) {
    $f = Get-ChildItem $rec -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($f) { A ('oplog=' + $f.Name + ' ' + $f.LastWriteTime + ' ' + $f.Length + 'B'); A (((Get-Content $f.FullName -Tail 25 -ErrorAction SilentlyContinue)) -join "`r`n") } else { A 'oplog empty' }
} else { A 'no operationRecords' }
A '--- leidian1 identity ---'
$cfg = 'C:\LDPlayer\LDPlayer9\vms\leidian1\leidian.vbox'
if (Test-Path $cfg) { A ('leidian1 vbox=' + (Get-Item $cfg).Length + 'B mtime=' + (Get-Item $cfg).LastWriteTime) }
$c1 = 'C:\LDPlayer\LDPlayer9\leidian1.config'
if (Test-Path $c1) { A (((Get-Content $c1 | Select-String -Pattern 'playerName|adbDebug|resolution' | Select-Object -First 6) -join ' | ')) }
A '--- cleanup logs ---'
A (((Get-ChildItem 'C:\px-signup\*clean*','C:\px-signup\*fleet*' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.LastWriteTime.ToString('MM-dd HH:mm') + ' ' + $_.Length }) -join "`r`n"))
(Get-Content $out -Raw)
