$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $ld quit --index 2 2>&1 | Out-Null
Start-Sleep -Seconds 8
"copy_begin"
$c = & $ld copy --name cd4 --from 2 2>&1
"copy_out=" + (($c -join ' ').Trim()) + " rc=$LASTEXITCODE"
Start-Sleep -Seconds 3
& $ld list2 | Select-String -Pattern 'cd4|LDPlayer-11|LDPlayer-12'
$newIdx = -1
$lines = & $ld list2
foreach ($ln in $lines) {
    if ($ln -match '^(\d+),cd4,') { $newIdx = [int]$matches[1] }
}
"new_idx=$newIdx"
if ($newIdx -ge 0) {
    $v = Test-Path ("C:\LDPlayer\LDPlayer9\vms\leidian$newIdx\leidian.vbox")
    "vbox=$v"
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$newIdx.config"
    if (Test-Path $cfg) {
        $j = Get-Content $cfg -Raw
        if ($j -notmatch '"basicSettings\.adbDebug"') {
            $j = [regex]::Replace($j, '\{', '{"basicSettings.adbDebug": 1,', 1)
            Set-Content $cfg -Value $j -Encoding ASCII -NoNewline
            "adbdebug_patched"
        } else { "adbdebug_present" }
    } else { "cfg_missing=$cfg" }
    & $ld quit --index $newIdx 2>&1 | Out-Null
    Set-Content 'C:\px-signup\instances.txt' -Value $newIdx -Encoding ASCII
    & schtasks /end /tn px_cycle 2>&1 | Out-Null
    Start-Sleep -Seconds 3
    & schtasks /run /tn px_cycle 2>&1 | Out-Null
    $port = 5555 + (2 * $newIdx)
    $ok = $false
    for ($t = 0; $t -lt 30; $t++) {
        Start-Sleep -Seconds 10
        & $adm connect ("127.0.0.1:" + $port) 2>&1 | Out-Null
        $b = ((& $adm -s ("127.0.0.1:" + $port) shell getprop sys.boot_completed 2>&1) -join '').Trim()
        if ($b -eq '1') { $ok = $true; break }
    }
    "clone_boot=$ok port=$port"
} else { "no_new_index" }
