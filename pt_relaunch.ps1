$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
Get-Process dnplayer, Ld9BoxHeadless, Ld9BoxSVC -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 6
'after_kill=' + ((Get-Process Ld9BoxHeadless, Ld9BoxSVC, dnplayer -ErrorAction SilentlyContinue | Measure-Object).Count)
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 45
'row20=' + (((& $ld list2 2>&1) | Where-Object { $_ -match '^20,' }))
'boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
'launch_out=' + ((Get-Content 'C:\px-signup\ldlaunch_all.out' -Tail 4 -ErrorAction SilentlyContinue) -join ' | ')
