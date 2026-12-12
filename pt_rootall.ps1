$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$ok = 0; $bad = @()
foreach ($i in $slots) {
    (& $lc quit --index $i) | Out-Null
    Start-Sleep -Seconds 3
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (-not (Test-Path $p)) { $bad += $i; continue }
    try {
        $j = Get-Content $p -Raw | ConvertFrom-Json
        $j | Add-Member -NotePropertyName 'basicSettings.rootPermission' -NotePropertyValue 1 -Force
        $j | Add-Member -NotePropertyName 'basicSettings.adbDebug' -NotePropertyValue 1 -Force
        $j | ConvertTo-Json -Depth 12 | Set-Content $p -Encoding UTF8
        $ok++
    } catch { $bad += $i }
}
'patched=' + $ok + ' bad=' + ($bad -join ',')
Set-Content 'C:\px-signup\instances.txt' (($slots) -join "`r`n") -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 3
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
'boot_started'
