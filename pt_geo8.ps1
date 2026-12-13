$out = 'C:\px-signup\geo8.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
for ($i = 1; $i -le 5; $i++) {
    Start-Sleep -Seconds 40
    (& $a connect $d) 2>&1 | Out-Null
    Start-Sleep -Seconds 6
    $dev = (((& $a devices 2>&1) -join ' ').Trim() -replace '\s+', ' ')
    A ("try$i " + $dev)
    if ($dev -match "$([regex]::Escape($d)) device") { break }
}
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' | ' + ((& $a -s $d shell wm density 2>&1) -join '')))
$vline = ((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) | ForEach-Object { $_.Line.Trim() }) -join ''
A ('ver=' + $vline)
(Get-Content $out -Raw)
