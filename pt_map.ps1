$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
'boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
$rows = & $ld list2 2>&1
'rows=' + $rows.Count
$rows | Select-Object -First 3
'cfg2_adb=' + ((Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -ErrorAction SilentlyContinue | Select-String 'adb|resolution|width|height' | ForEach-Object { $_.Line.Trim() }) -join ' ; ')
'cfg2_cpu=' + ((Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -ErrorAction SilentlyContinue | Select-String 'cpu|memory' | ForEach-Object { $_.Line.Trim() }) -join ' ; ')
