$out = 'C:\px-signup\geo7.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
# kill the hung box for idx2 only
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue)) {
    if ($p.CommandLine -match 'leidian2') { A ('kill pid=' + $p.ProcessId); Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
}
Start-Sleep -Seconds 6
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
# base geometry + adb before cloning
$bcfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian0.config'
$raw = [System.IO.File]::ReadAllText($bcfg)
$raw = [regex]::Replace($raw, '"advancedSettings\.resolution"\s*:\s*\{[^}]+\}', '"advancedSettings.resolution": {' + "`r`n" + '        "width": 720,' + "`r`n" + '        "height": 1280' + "`r`n" + '    }')
$raw = $raw -replace '"advancedSettings\.resolutionDpi"\s*:\s*\d+', '"advancedSettings.resolutionDpi": 320'
$raw = $raw -replace '"basicSettings\.adbDebug"\s*:\s*0', '"basicSettings.adbDebug": 1'
[System.IO.File]::WriteAllText($bcfg, $raw)
A ('base_res=[' + (((Get-Content $bcfg | Select-String -Pattern 'advancedSettings.resolution"|resolutionDpi|adbDebug' | ForEach-Object { $_.Line.Trim() }) -join ' ; ')) + ']')
# remove idx2 and re-copy
(& $lc remove --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 8
if (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2') { Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2' -Recurse -Force -ErrorAction SilentlyContinue; A 'folder2_removed' }
(& $lc copy --name 'LDPlayer-2' --from 0) 2>&1 | Out-Null
Start-Sleep -Seconds 4
A '--- list2 ---'
A (((& $lc list2 2>&1)) -join "`r`n")
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 110
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 15
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' | ' + ((& $a -s $d shell wm density 2>&1) -join '')))
$vline = ((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) | ForEach-Object { $_.Line.Trim() }) -join ''
A ('ver=' + $vline)
(Get-Content $out -Raw)
