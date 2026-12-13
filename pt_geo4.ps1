$out = 'C:\px-signup\geo4.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
A '--- list2 ---'
A (((& 'C:\LDPlayer\LDPlayer9\ldconsole.exe' list2 2>&1)) -join "`r`n")
$lines = Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config'
$i = ($lines | Select-String -Pattern 'advancedSettings.resolution"' | Select-Object -First 1).LineNumber
if ($i) { A ('res=' + (($lines[($i - 1)..([Math]::Min($i + 7, $lines.Count - 1))]) -join ' ').Trim()) }
$lg = 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log'
if (Test-Path $lg) { A ('vbox=' + (Get-Item $lg).Length + 'B'); A (((Get-Content $lg -Tail 8)) -join "`r`n") } else { A 'no vboxlog for leidian2' }
(Get-Content $out -Raw)
