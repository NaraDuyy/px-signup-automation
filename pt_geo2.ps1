$out = 'C:\px-signup\geo2.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $lc quit --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 8
$r = (& $lc modify --index 2 --resolution 720,1280,320) 2>&1
A ('modify_out=[' + ($r -join ' ') + '] rc=' + $LASTEXITCODE)
Start-Sleep -Seconds 2
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config'
A ('cfg_res=[' + ((Select-String -Path $cfg -Pattern 'resolution' -ErrorAction SilentlyContinue | Select-Object -First 2 | ForEach-Object { $_.Line.Trim() }) -join ' | ') + ']')
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 70
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 12
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' ' + ((& $a -s $d shell wm density 2>&1) -join '')))
(& $a -s $d shell wm size reset) 2>&1 | Out-Null
Start-Sleep -Seconds 2
A ('wm_reset=' + (((& $a -s $d shell wm size 2>&1) -join '')))
A ('ver=' + (((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName|installerPackageName' | Select-Object -First 2 | ForEach-Object { $_.Line.Trim() }) -join ' | ')))
(Get-Content $out -Raw)
