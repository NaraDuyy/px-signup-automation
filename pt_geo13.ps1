$out = 'C:\px-signup\geo13.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { A ('kill dnplayer ' + $_.Id); Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | ForEach-Object { A ('kill box ' + $_.Id); Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 10
$after = Get-Process | Where-Object { $_.ProcessName -match 'dnplayer|Ld9Box' } | ForEach-Object { $_.ProcessName + ':' + $_.Id }
A ('procs_after=[' + ($after -join ' ') + ']')
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 45
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
$cmds = @()
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue)) { $cmds += ($p.CommandLine -replace '\s+', ' ') }
A ('boxes_cmd=' + ($cmds -join ' | '))
A ('log=' + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log'))
Start-Sleep -Seconds 70
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 12
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim() -replace '\s+', ' '))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' | ' + ((& $a -s $d shell wm density 2>&1) -join '')))
$vline = ((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) | ForEach-Object { $_.Line.Trim() }) -join ''
A ('ver=' + $vline)
(Get-Content $out -Raw)
