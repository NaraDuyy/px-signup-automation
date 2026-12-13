$out = 'C:\px-signup\ld1c.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
A ('listen=' + (((netstat -ano | Select-String ':555[0-9]|:556[0-9]') -join ' ')).Trim())
(& $a kill-server) 2>&1 | Out-Null
Start-Sleep -Seconds 2
(& $a start-server) 2>&1 | Out-Null
Start-Sleep -Seconds 3
foreach ($p in 5555, 5557) { (& $a connect ('127.0.0.1:' + $p)) 2>&1 | Out-Null }
Start-Sleep -Seconds 5
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s 127.0.0.1:5557 shell wm size 2>&1) -join '')))
A ('id=' + (((& $a -s 127.0.0.1:5557 shell id 2>&1) -join '')))
A ('ver=' + (((& $a -s 127.0.0.1:5557 shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) -join '')))
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
(Get-Content $out -Raw)
