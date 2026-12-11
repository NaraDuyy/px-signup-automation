$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
(netstat -ano | Select-String -Pattern ':55[0-9][0-9]\s' | Select-String 'LISTENING') | ForEach-Object { "  " + $_.Line.Trim() }
