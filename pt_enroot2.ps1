$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
(& $lc quit --index 17) | Out-Null
Start-Sleep -Seconds 8
$raw = Get-Content $p -Raw
$rep = '"basicSettings.adbDebug": 1,' + "`r`n" + '    "basicSettings.rootPermission": 1,'
if ($raw.Contains('"basicSettings.rootPermission"')) {
    $i = $raw.IndexOf('"basicSettings.rootPermission"')
    $tail = $raw.Substring($i)
    $tail = $tail.Substring(0, $tail.IndexOf(','))
    $raw = $raw.Replace($tail, '"basicSettings.rootPermission": 1')
} elseif ($raw.Contains('"basicSettings.adbDebug": 1,')) {
    $raw = $raw.Replace('"basicSettings.adbDebug": 1,', $rep)
} else { 'NO_ANCHOR' }
Set-Content $p -Value $raw -Encoding UTF8 -NoNewline
((Get-Content $p -Raw) -split "`n" | Where-Object { $_ -match 'rootPermission' }) -join ' | '
Set-Content 'C:\px-signup\instances.txt' '17' -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 100
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
(& $a connect 127.0.0.1:5589) | Out-Null
'id=' + ((& $a -s 127.0.0.1:5589 shell id) -join ' ')
'lsok=' + ((& $a -s 127.0.0.1:5589 shell "ls /data/data/com.roblox.client/app_webview 2>&1") -join ' ')
