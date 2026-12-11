$p = 28056
"--- listeners for pid $p ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.OwningProcess -eq $p } | ForEach-Object { "$($_.LocalAddress):$($_.LocalPort)" }
"--- adb devices ---"
((& 'C:\LDPlayer\LDPlayer9\adb.exe' devices 2>&1) -join "`n")
"--- vbox31 log tail ---"
$lg = 'C:\LDPlayer\LDPlayer9\vms\leidian31\Logs\VBox.log'
if (Test-Path $lg) { Get-Content $lg -Tail 12 } else { "no log" }
