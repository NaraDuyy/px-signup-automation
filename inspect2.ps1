"---- leidian2.config ----"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Raw
"---- leidian2 files ----"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' -Force | ForEach-Object { $_.Name + ' ' + $_.Length }
"---- leidian2.vbox ----"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian2\leidian.vbox' -Raw
