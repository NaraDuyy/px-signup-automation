Get-Process dnplayer, Ld9BoxHeadless, Ld9BoxSVC -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 5
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 2
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 250
'boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
(& $a connect 127.0.0.1:5589) | Out-Null
Start-Sleep -Seconds 3
'echo17=' + ((& $a -s 127.0.0.1:5589 shell echo ok) -join ' ')
'id17=' + (((& $a -s 127.0.0.1:5589 shell id) -join ' ') -replace 'groups.*', '')
