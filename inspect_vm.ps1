$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"---- copy help ----"
(& $ld copy) 2>&1 | Out-String
"---- leidian2.config ----"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Raw
"---- leidian3.config ----"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian3.config' -Raw
"---- leidian2 dir ----"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' | ForEach-Object { $_.Name + ' ' + $_.Length }
"---- vbox head ----"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian2\leidian.vbox' -TotalCount 40
