$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian5.config'
$j = Get-Content $p -Raw
if ($j -notmatch 'basicSettings\.adbDebug') {
    $j = $j -replace '^\{', "{`r`n    `"basicSettings.adbDebug`": 1,"
    Set-Content $p -Value $j -Encoding UTF8
}
"adb5=" + ((Select-String -Path $p -Pattern 'adbDebug').Line -join '')
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $ld quit --index 5 2>&1 | Out-Null
Start-Sleep -Seconds 3
Set-Content 'C:\px-signup\instances.txt' -Value '5' -Encoding ASCII
& schtasks /run /tn px_cycle 2>&1 | Out-Null
"launch5"
