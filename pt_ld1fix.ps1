$out = 'C:\px-signup\ld1e.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian1.config'
$raw = [System.IO.File]::ReadAllText($cfg)
if ($raw -notmatch 'adbDebug') {
    $i = $raw.IndexOf('{')
    $raw = $raw.Substring(0, $i + 1) + "`r`n    `"basicSettings.adbDebug`": 1," + $raw.Substring($i + 1)
    [System.IO.File]::WriteAllText($cfg, $raw)
    A 'patched=1'
} else { A 'already has key' }
A ('now=[' + ((Select-String -Path $cfg -Pattern 'adbDebug' | Select-Object -First 1).Line.Trim()) + ']')
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
(& $lc quit --index 1) 2>&1 | Out-Null
Start-Sleep -Seconds 8
(& schtasks /run /tn ld1boot) 2>&1 | Out-Null
A 'relaunched'
Start-Sleep -Seconds 80
(& $a kill-server) 2>&1 | Out-Null
Start-Sleep -Seconds 2
(& $a start-server) 2>&1 | Out-Null
(& $a connect 127.0.0.1:5557) 2>&1 | Out-Null
Start-Sleep -Seconds 10
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s 127.0.0.1:5557 shell wm size 2>&1) -join '')))
A ('id=' + (((& $a -s 127.0.0.1:5557 shell id 2>&1) -join '')))
A ('pkg=' + (((& $a -s 127.0.0.1:5557 shell pm list packages com.roblox.client 2>&1) -join '')))
A ('ver=' + (((& $a -s 127.0.0.1:5557 shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) -join '')))
(Get-Content $out -Raw)
