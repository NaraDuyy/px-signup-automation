param([string]$U = 'ldzdark8801')
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
(& $a connect $d) | Out-Null
$h = 'none'
for ($i = 1; $i -le 4; $i++) {
    (& $a -s $d shell am force-stop com.roblox.client) | Out-Null
    Start-Sleep -Seconds 3
    Remove-Item 'C:\px-signup\awdata' -Recurse -Force -ErrorAction SilentlyContinue
    (& $a -s $d pull /data/data/com.roblox.client/app_webview 'C:\px-signup\awdata' 2>&1) | Out-Null
    $h = (& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\ld_harvest.py' $U 2>&1) -join ' '
    if ($h -match 'cookie_ok') { break }
    Start-Sleep -Seconds 8
}
'harvest: ' + $h
