$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
function F($m) { Add-Content -Path 'C:\px-signup\fleet_ls.log' -Value ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) -Encoding UTF8 }
Set-Content 'C:\px-signup\fleet_ls.log' -Value ('=== provision ' + $slots.Count + ' slots ===') -Encoding UTF8
foreach ($i in $slots) {
    & $ld quit --index $i 2>&1 | Out-Null
    Start-Sleep -Seconds 2
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (Test-Path $cfg) {
        $j = Get-Content $cfg -Raw
        if ($j -notmatch '"basicSettings\.adbDebug"') {
            $j = [regex]::Replace($j, '\{', '{"basicSettings.adbDebug": 1,', 1)
            Set-Content $cfg -Value $j -Encoding ASCII -NoNewline
            F "adbdebug_patched idx=$i"
        }
    }
    & $ld modify --index $i --resolution 1280,720,320 2>&1 | Out-Null
    & $ld modify --index $i --cpu 2 --memory 2048 2>&1 | Out-Null
    & $ld modify --index $i --imei auto --mac auto 2>&1 | Out-Null
    Start-Sleep -Milliseconds 500
    $row = ((& $ld list2 2>&1) | Where-Object { $_ -match "^$i," })
    $p = $row -split ','
    F ("idx=$i res=" + $p[7] + 'x' + $p[8] + '@' + $p[9])
}
Set-Content 'C:\px-signup\instances.txt' -Value ($slots -join "`r`n") -Encoding ASCII
F ('instances_written=' + ($slots -join ','))
'provisioned=' + $slots.Count
