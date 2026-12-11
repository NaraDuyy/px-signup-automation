$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"--- kill vm + frontend ---"
Get-Process dnplayer,dnconsole,Ld9BoxHeadless,LdVBoxHeadless -ErrorAction SilentlyContinue | ForEach-Object { "  kill " + $_.ProcessName + " " + $_.Id; Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 8
"--- task: relay + launch index 2 ---"
Get-Process wscript -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force }
schtasks /end /tn px_cycle | Out-Null
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 45
"--- state ---"
(& $lc list2) | Where-Object { $_ -match '^2,' } | ForEach-Object { "  " + $_ }
(netstat -ano | Select-String ':55[0-9][0-9]\s') | Select-Object -First 2 | ForEach-Object { "  " + $_.Line.Trim() }
(netstat -ano | Select-String '18080') | Select-Object -First 1 | ForEach-Object { "  " + $_.Line.Trim() }
