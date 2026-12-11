$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) { if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Seconds 3 }
"clean=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2\player_life', 'C:\LDPlayer\LDPlayer9\vms\leidian3\player_life' -Force -ErrorAction SilentlyContinue
& $ld launch --index 2
Start-Sleep -Seconds 25
& $ld launch --index 3
Start-Sleep -Seconds 100
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
