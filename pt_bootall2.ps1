Get-Process dnplayer, Ld9BoxHeadless, Ld9BoxSVC -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 5
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 2
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 250
'boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count
