$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian1.config'
$j = Get-Content $p -Raw
if ($j -notmatch 'basicSettings\.adbDebug') {
    $j = $j -replace '^\{', "{`r`n    `"basicSettings.adbDebug`": 1," 
    Set-Content $p -Value $j -Encoding UTF8
}
"adb1=" + ((Select-String -Path $p -Pattern 'adbDebug').Line -join '')
& $ld modify --index 1 --resolution 720,1280 --cpu 2 --memory 2048 2>&1 | Out-Null
& $ld rename --index 1 --rename rb1 2>&1 | Out-Null
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 3
Set-Content 'C:\px-signup\instances.txt' -Value '1' -Encoding ASCII
& schtasks /run /tn px_cycle 2>&1 | Out-Null
"launch1"
