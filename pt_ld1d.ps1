$out = 'C:\px-signup\ld1d.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$cfg = 'C:\LDPlayer\LDPlayer9\leidian1.config'
$dbg = (Select-String -Path $cfg -Pattern 'adbDebug' -ErrorAction SilentlyContinue | Select-Object -First 1).Line
A ('adbDebug_line=[' + $dbg + ']')
A ('connect_out=' + (((& $a connect 127.0.0.1:5557) 2>&1) -join ' '))
Start-Sleep -Seconds 20
A ('devs_l=' + (((& $a devices -l 2>&1) -join ' ').Trim()))
if (-not ($dbg -match ':\s*1')) {
    $raw = [System.IO.File]::ReadAllText($cfg)
    if ($dbg) { $raw = $raw.Replace($dbg.Trim(), '"basicSettings.adbDebug": 1,') }
    elseif ($raw -match '"basicSettings\.\w+":') { $raw = $raw.Replace('"basicSettings.playerName"', '"basicSettings.adbDebug": 1,' + "`r`n" + '    "basicSettings.playerName"') }
    [System.IO.File]::WriteAllText($cfg, $raw)
    A ('patched=1 newline=[' + ((Select-String -Path $cfg -Pattern 'adbDebug' | Select-Object -First 1).Line) + ']')
    (& schtasks /run /tn ld1boot) 2>&1 | Out-Null
    (& $lc quit --index 1) 2>&1 | Out-Null
    Start-Sleep -Seconds 8
    (& schtasks /run /tn ld1boot) 2>&1 | Out-Null
    Start-Sleep -Seconds 75
    (& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null; Start-Sleep -Seconds 3
    A ('connect2=' + (((& $a connect 127.0.0.1:5557) 2>&1) -join ' '))
    Start-Sleep -Seconds 15
    A ('devs2=' + (((& $a devices 2>&1) -join ' ').Trim()))
    A ('wm2=' + (((& $a -s 127.0.0.1:5557 shell wm size 2>&1) -join '')))
}
(Get-Content $out -Raw)
