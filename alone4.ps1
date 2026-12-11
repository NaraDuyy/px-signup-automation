$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) { if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Seconds 3 }
"boxes_after_stop=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Set-Content 'C:\px-signup\instances.txt' "4"
Start-Sleep -Seconds 2
& $ld launch --index 4
"launch_rc=$LASTEXITCODE"
Start-Sleep -Seconds 100
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | Sort-Object LocalPort | ForEach-Object { 'port ' + $_.LocalPort }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $a connect 127.0.0.1:5563
(& $a -s 127.0.0.1:5563 shell getprop sys.boot_completed)
"---- ldplayer own logs ----"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian4\Logs' | Sort-Object LastWriteTime -Descending | Select-Object -First 6 | ForEach-Object { $_.Name + ' ' + [math]::Round($_.Length / 1KB, 1) + 'KB ' + $_.LastWriteTime.ToString('HH:mm:ss') }
