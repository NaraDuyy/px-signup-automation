$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
& $ld remove --name rb4 2>&1
Start-Sleep -Seconds 2
"--- list after remove ---"
& $ld list2 | Select-String 'rb4'
if (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian4') { Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian4' -Recurse -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
& $ld add --name rb4 2>&1
"add_rc=$LASTEXITCODE"
"--- leidian4 ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian4' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
& $ld modify --name rb4 --cpu 2 --memory 2048 --resolution 720,1280,320
"mod_rc=$LASTEXITCODE"
"--- list2 ---"
& $ld list2 | Select-String 'rb4'
"--- ports ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
