$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$fixed = 0; $had = 0
foreach ($i in $slots) {
    (& $lc quit --index $i) | Out-Null
    Start-Sleep -Seconds 2
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (-not (Test-Path $p)) { continue }
    $raw = [System.IO.File]::ReadAllText($p)
    if ($raw.Contains('"basicSettings.adbDebug"')) { $had++; continue }
    if ($raw.StartsWith('{')) {
        $raw = $raw.Substring(0, 1) + "`r`n    `"basicSettings.adbDebug`": 1," + $raw.Substring(1)
        [System.IO.File]::WriteAllText($p, $raw)
        $fixed++
    }
}
"adb_fixed=$fixed already=$had"
$p17 = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
'cfg17_adb=' + ((([System.IO.File]::ReadAllText($p17)) -split "`n" | Where-Object { $_ -match 'adbDebug' }) -join ' | ')
Set-Content 'C:\px-signup\instances.txt' (($slots) -join "`r`n") -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 3
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 250
'boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$devs = (& $a devices 2>&1) -join ' '
'devs=' + (($devs -split "`n" | Where-Object { $_ -match ':\d+' }).Count)
