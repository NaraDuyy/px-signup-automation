$ErrorActionPreference = 'SilentlyContinue'
"--- tunnel proc ---"
Get-Process ssh -ErrorAction SilentlyContinue | ForEach-Object { "  pid=" + $_.Id + " start=" + $_.StartTime.ToString('HH:mm:ss') }
"--- log ---"
Get-Content 'C:\agent-work\tunnel.log' -ErrorAction SilentlyContinue
"--- err ---"
Get-Content 'C:\agent-work\tunnel.err' -ErrorAction SilentlyContinue
"--- outbound 443 to relay ---"
"  pinggy_443=" + (Test-NetConnection -ComputerName 'a.pinggy.io' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
