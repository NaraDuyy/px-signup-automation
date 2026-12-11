$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $ld quit --index 11 2>&1 | Out-Null
foreach ($i in 2, 3, 5) {
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (Test-Path $cfg) {
        $j = Get-Content $cfg -Raw
        $j = $j -replace '"basicSettings\.adbDebug"\s*:\s*0', '"basicSettings.adbDebug": 1'
        Set-Content $cfg -Value $j -Encoding UTF8
    }
}
"adb2=" + ((Select-String -Path 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Pattern adbDebug).Line -join '')
"adb3=" + ((Select-String -Path 'C:\LDPlayer\LDPlayer9\vms\config\leidian3.config' -Pattern adbDebug).Line -join '')
"adb5=" + ((Select-String -Path 'C:\LDPlayer\LDPlayer9\vms\config\leidian5.config' -Pattern adbDebug).Line -join '')
Set-Content 'C:\px-signup\instances.txt' -Value ("2`r`n3`r`n5") -Encoding ASCII
"instances=" + ((Get-Content 'C:\px-signup\instances.txt') -join ',')
& schtasks /run /tn px_cycle 2>&1 | Out-Null
"launched"
