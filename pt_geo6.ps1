$out = 'C:\px-signup\geo6.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $lc quit --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 10
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2\player_life' -Force -ErrorAction SilentlyContinue
if (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2\Snapshots') { Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2\Snapshots' -Recurse -Force -ErrorAction SilentlyContinue; A 'snapshots_removed' }
A ('boxes_after_quit=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 100
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 15
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('boot=' + (((& $a -s $d shell getprop sys.boot_completed 2>&1) -join '')))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' | ' + ((& $a -s $d shell wm density 2>&1) -join '')))
A ('pkg=' + (((& $a -s $d shell pm list packages com.roblox.client 2>&1) -join '')))
(Get-Content $out -Raw)
