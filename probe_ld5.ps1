$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- usage rest ---"
$u = & "$ld\ldconsole.exe" 2>&1
($u | Select-Object -Skip 29) | ForEach-Object { "  " + $_ }
"--- listening 55xx ---"
(netstat -ano | Select-String -Pattern ':55\d\d\s') | ForEach-Object { "  " + $_.Line.Trim() }
"--- adb restart + connect ---"
& "$ld\adb.exe" kill-server | Out-Null
Start-Sleep -Seconds 1
& "$ld\adb.exe" connect 127.0.0.1:5557
& "$ld\adb.exe" devices
