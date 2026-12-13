$out = 'C:\px-signup\ld1z.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
A '--- list2 ---'
A (((& 'C:\LDPlayer\LDPlayer9\ldconsole.exe' list2 2>&1)) -join "`r`n")
$lg = 'C:\LDPlayer\LDPlayer9\vms\leidian1\Logs\VBox.log'
if (Test-Path $lg) { A ('vboxlog=' + (Get-Item $lg).Length + 'B'); A (((Get-Content $lg -Tail 14 -ErrorAction SilentlyContinue)) -join "`r`n") } else { A 'no vboxlog' }
A ('task=' + (((& schtasks /query /tn ld1boot /fo LIST 2>&1 | Select-String 'Status|Last Result') -join ' ')))
(Get-Content $out -Raw)
