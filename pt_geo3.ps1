$out = 'C:\px-signup\geo3.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
A ('res_block=[' + (((Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' | Select-String -Pattern 'advancedSettings.resolution' -Context 0,6) | ForEach-Object { $_.Line.Trim() }) -join ' ; ') + ']')
for ($i = 1; $i -le 4; $i++) {
    Start-Sleep -Seconds 30
    (& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
    (& $a connect $d) 2>&1 | Out-Null
    Start-Sleep -Seconds 8
    $dev = (((& $a devices 2>&1) -join ' ').Trim())
    A ("try$i devs=" + $dev)
    if ($dev -match "$([regex]::Escape($d))\s+device") { break }
}
(& $a -s $d shell wm size reset) 2>&1 | Out-Null
Start-Sleep -Seconds 2
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' | ' + ((& $a -s $d shell wm density 2>&1) -join '')))
A ('ver=' + (((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName|installerPackageName' | Select-Object -First 2 | ForEach-Object { $_.Line.Trim() }) -join ' | ')))
(Get-Content $out -Raw)
