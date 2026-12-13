$out = 'C:\px-signup\geo9.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
A '--- list2 ---'
A (((& 'C:\LDPlayer\LDPlayer9\ldconsole.exe' list2 2>&1)) -join "`r`n")
A '--- boxes by cmdline ---'
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue)) { A ('  pid=' + $p.ProcessId + ' ' + ($p.CommandLine -replace '\s+', ' ').Substring(0, [Math]::Min(160, $p.CommandLine.Length))) }
$lg = 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log'
if (Test-Path $lg) { A ('vbox2=' + (Get-Item $lg).Length + 'B mtime=' + (Get-Item $lg).LastWriteTime.ToString('HH:mm:ss')); A (((Get-Content $lg -Tail 10)) -join "`r`n") } else { A 'no vbox2 log' }
A ('task=' + (((& schtasks /query /tn ld2boot /fo LIST 2>&1 | Select-String 'Status|Last Result|Last Run') -join ' ; ')))
(Get-Content $out -Raw)
