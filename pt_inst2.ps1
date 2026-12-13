$out = 'C:\px-signup\inst2.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$p = (& $a -s $d push 'C:\px-signup\roblox_full.apk' '/data/local/tmp/r.apk' 2>&1) -join ' '
A ('push=' + $p)
A ('uninst=' + (((& $a -s $d shell pm uninstall com.roblox.client) 2>&1) -join ''))
A ('install=' + (((& $a -s $d shell pm install -i com.android.vending /data/local/tmp/r.apk) 2>&1) -join ''))
Start-Sleep -Seconds 8
$v = ((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName|installerPackageName' | Select-Object -First 2) | ForEach-Object { $_.Line.Trim() }) -join ' | '
A ('ver=[' + $v + ']')
A ('path=' + (((& $a -s $d shell pm path com.roblox.client) 2>&1) -join ''))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '')))
(Get-Content $out -Raw)
