$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
Start-Sleep -Seconds 40
$rows = & "$ld\ldconsole.exe" list2
"list2:"
$rows | ForEach-Object { "  " + $_ }
$line = $rows | Where-Object { $_ -match ',rb1,' } | Select-Object -First 1
$f = $line -split ','
$port = $f[5]
"adb_port=$port state=" + $f[4]
"--- netstat for port ---"
(netstat -ano | Select-String -Pattern (":" + $port + "\s")) | ForEach-Object { "  " + $_.Line.Trim() }
"--- connect ---"
& "$ld\adb.exe" connect ("127.0.0.1:" + $port)
& "$ld\adb.exe" devices
"--- shell test ---"
$o = & "$ld\adb.exe" -s ("127.0.0.1:" + $port) shell getprop ro.product.model 2>&1
"  model=" + ($o -join ' | ')
$o2 = & "$ld\ldconsole.exe" adb --name rb1 --command "shell getprop ro.build.version.release" 2>&1
"  ldconsole_adb=" + ($o2 -join ' | ')
