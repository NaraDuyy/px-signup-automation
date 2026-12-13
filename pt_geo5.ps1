$out = 'C:\px-signup\geo5.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
A ('adbDebug=[' + ((Select-String -Path 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Pattern 'adbDebug' | Select-Object -First 1).Line.Trim()) + ']')
(& $a reconnect offline) 2>&1 | Out-Null
Start-Sleep -Seconds 15
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('boot=' + (((& $a -s $d shell getprop sys.boot_completed 2>&1) -join '')))
A ('bootanim=' + (((& $a -s $d shell getprop init.svc.bootanim 2>&1) -join '')))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '')))
(Get-Content $out -Raw)
