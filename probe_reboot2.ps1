$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
(& $lc quit --index 2) 2>&1 | ForEach-Object { "quit: " + $_ }
Start-Sleep -Seconds 6
Start-Process -FilePath $lc -ArgumentList @('launch','--index','2') -WindowStyle Hidden
$port = $null
$ok = $false
for ($i = 1; $i -le 30; $i++) {
    Start-Sleep -Seconds 5
    $line = (& $lc list2) | Where-Object { $_ -match '^2,' } | Select-Object -First 1
    $f = $line -split ','
    $port = $f[5]
    if ($port -and $port -ne '-1' -and $port -ne '0') {
        & $a connect ("127.0.0.1:" + $port) | Out-Null
        $e = (& $a -s ("127.0.0.1:" + $port) shell echo ok 2>&1) -join ''
        if ($e.Trim() -eq 'ok') { "booted port=$port after " + ($i*5) + "s"; $ok = $true; break }
    }
}
"adb_ok=" + $ok + " port=" + $port
if ($ok) {
    $d = "127.0.0.1:" + $port
    "size=[" + ((& $a -s $d shell wm size) -join '') + "]"
    "http_proxy=[" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
    "roblox=[" + ((& $a -s $d shell pm path com.roblox.client) -join '') + "]"
}
