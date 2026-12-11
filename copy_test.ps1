$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"--- rb4 dir ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian4' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
"--- rb2 dir ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
"--- list2 now ---"
& $ld list2
"--- copy rb5 (visible) ---"
& $ld remove --name rb5 2>&1
Start-Sleep -Seconds 2
& $ld copy --name rb5 --from 2 2>&1
"copy_rc=$LASTEXITCODE"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian5' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
