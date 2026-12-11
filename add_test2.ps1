$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\config\leidian4.config' -Force -ErrorAction SilentlyContinue
if (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian4') { Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian4' -Recurse -Force -ErrorAction SilentlyContinue }
"deleted"
& $ld add --name rb4 2>&1
"add_rc=$LASTEXITCODE"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian4' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
& $ld list2 | Select-String 'rb4'
& $ld modify --name rb4 --cpu 2 --memory 2048 --resolution 720,1280,320
"mod_rc=$LASTEXITCODE"
