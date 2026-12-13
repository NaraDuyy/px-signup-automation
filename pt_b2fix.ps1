$out = 'C:\px-signup\b2fix.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $lc quit --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 6
A ('modify=' + (((& $lc modify --index 2 --resolution 720,1280,320 --cpu 2 --memory 2048) 2>&1) -join ' '))
Start-Sleep -Seconds 2
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 70
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 10
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' ' + ((& $a -s $d shell wm density 2>&1) -join '')))
A '--- push apk ---'
$p = (& $a -s $d push 'C:\px-signup\roblox_full.apk' '/data/local/tmp/r.apk' 2>&1) -join ' '
A ('push=' + $p)
A ('uninst=' + (((& $a -s $d shell pm uninstall com.roblox.client) 2>&1) -join ''))
A ('install=' + (((& $a -s $d shell pm install -i com.android.vending /data/local/tmp/r.apk) 2>&1) -join ''))
A ('ver=' + (((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) -join '')))
A ('wm2=' + (((& $a -s $d shell wm size 2>&1) -join '')))
(Get-Content $out -Raw)
