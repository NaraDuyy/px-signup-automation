$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$log = 'C:\px-signup\monitor.log'
Remove-Item $log -Force -ErrorAction SilentlyContinue
for ($i = 0; $i -lt 28; $i++) {
    $box = (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
    $ui = (Get-Process dnplayer -ErrorAction SilentlyContinue | Measure-Object).Count
    $port = (Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -eq 5559 } | Measure-Object).Count
    $bc = ''
    if ($port -gt 0) {
        (& $a connect 127.0.0.1:5559) | Out-Null
        $bc = (& $a -s 127.0.0.1:5559 shell getprop sys.boot_completed 2>$null) -join ''
    }
    Add-Content $log ((Get-Date).ToString('HH:mm:ss') + " box=$box ui=$ui port=$port boot=$bc")
    Start-Sleep -Seconds 15
}
Add-Content $log 'MONITOR_DONE'
