$ErrorActionPreference = 'SilentlyContinue'
"vbs_marker mtime=" + (Get-Item 'C:\px-signup\vbs_marker.txt').LastWriteTime.ToString('HH:mm:ss')
"vbs_marker tail:"
Get-Content 'C:\px-signup\vbs_marker.txt' -Tail 3
"mode.txt bytes:"
$b = [IO.File]::ReadAllBytes('C:\px-signup\mode.txt')
"  len=" + $b.Length + " hex=" + (($b | ForEach-Object { $_.ToString('x2') }) -join ' ')
"px_cycle.vbs:"
Get-Content 'C:\px-signup\px_cycle.vbs'
"task user:"
(schtasks /query /tn px_cycle /v /fo list | Select-String -Pattern 'Run As User|Logon Mode') | ForEach-Object { $_.Line.Trim() }
