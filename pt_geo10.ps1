$out = 'C:\px-signup\geo10.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$vms = 'C:\LDPlayer\LDPlayer9\vms'
A ('before=[' + (((Get-ChildItem "$vms\leidian2" -File -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ':' + $_.Length }) -join ', ')) + ']')
(& $lc remove --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 5
if (Test-Path "$vms\leidian2") { Remove-Item "$vms\leidian2" -Recurse -Force -ErrorAction SilentlyContinue }
$r = (& $lc copy --name 'LD9A' --from 0) 2>&1
A ('copy_out=[' + ($r -join ' ') + '] rc=' + $LASTEXITCODE)
Start-Sleep -Seconds 6
A '--- list2 ---'
A (((& $lc list2 2>&1)) -join "`r`n")
A ('dirs=[' + (((Get-ChildItem $vms -Directory | Where-Object { $_.Name -match 'leidian\d+$' } | ForEach-Object { $_.Name + ':' + (@(Get-ChildItem $_.FullName -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB) + 'MB' }) -join ', ')) + ']')
(Get-Content $out -Raw)
