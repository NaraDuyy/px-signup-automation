'launch_tail=' + ((Get-Content 'C:\px-signup\ldlaunch_all.out' -Tail 6 -ErrorAction SilentlyContinue) -join ' | ')
'svc=' + ((Get-Service | Where-Object { $_.Name -match 'Ld|VBox' } | ForEach-Object { $_.Name + '=' + $_.Status }) -join ' ')
'procs=' + ((Get-Process | Where-Object { $_.ProcessName -match 'Ld9|dnplayer|vbox' } | ForEach-Object { $_.ProcessName } | Sort-Object -Unique) -join ',')
