$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"--- leidian3 before ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian3' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
"--- leidian2 sizes ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
& $ld remove --name rb3
Start-Sleep -Seconds 3
& $ld copy --name rb3 --from 2
Start-Sleep -Seconds 5
& $ld modify --name rb3 --cpu 2 --memory 2048
& $ld modify --name rb3 --resolution 720,1280,320
"rc=$LASTEXITCODE"
"--- leidian3 after ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian3' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian3\player_life' -Force -ErrorAction SilentlyContinue
$cmd = 'cmd.exe /c "C:\LDPlayer\LDPlayer9\dnplayer.exe index=3 > C:\px-signup\dn3_out.txt 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\LDPlayer\LDPlayer9' } | Out-Null
Start-Sleep -Seconds 80
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"log3=" + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian3\Logs\VBox.log')
