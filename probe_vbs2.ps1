$ErrorActionPreference = 'SilentlyContinue'
$f = Get-Item 'C:\px-signup\px_cycle.vbs'
"vbs mtime=" + $f.LastWriteTime.ToString('HH:mm:ss') + " len=" + $f.Length
"--- first 4 lines ---"
Get-Content 'C:\px-signup\px_cycle.vbs' -TotalCount 4
"--- task ---"
$v = schtasks /query /tn px_cycle /v /fo list
($v | Select-String -Pattern 'Last Run Time|Last Result|Status') | ForEach-Object { $_.Line.Trim() }
"t_echo=" + (Test-Path 'C:\px-signup\t_echo.txt') + " t_ps=" + (Test-Path 'C:\px-signup\t_ps.txt')
"--- whoami / session of explorer ---"
(Get-Process explorer | Select-Object -First 1 | ForEach-Object { "explorer pid=" + $_.Id + " session=" + $_.SessionId })
