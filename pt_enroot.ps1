$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
(& $lc quit --index 17) | Out-Null
Start-Sleep -Seconds 8
$raw = Get-Content $p -Raw
if ($raw -notmatch 'rootPermission') {
    $raw = $raw -replace '"basicSettings.adbDebug": 1,', '"basicSettings.adbDebug": 1,' + "`r`n" + '    "basicSettings.rootPermission": 1,'
    Set-Content $p -Value $raw -Encoding UTF8
    'patched=1'
} else {
    $raw = $raw -replace '"basicSettings.rootPermission": \d', '"basicSettings.rootPermission": 1'
    Set-Content $p -Value $raw -Encoding UTF8
    'patched=existing'
}
(Get-Content $p -Raw) -split "`n" | Where-Object { $_ -match 'rootPermission' }
Set-Content 'C:\px-signup\instances.txt' '17' -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 90
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
(& $a connect 127.0.0.1:5589) | Out-Null
'id=' + ((& $a -s 127.0.0.1:5589 shell id) -join ' ')
