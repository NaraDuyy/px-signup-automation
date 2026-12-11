$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- disable the store that plants the mod ---"
(& $a -s $d shell pm disable-user --user 0 com.android.coreservice) | ForEach-Object { "  " + $_ }
"--- uninstall fake client ---"
(& $a -s $d shell pm uninstall com.roblox.client) | ForEach-Object { "  " + $_ }
(& $a -s $d shell pm uninstall --user 0 com.roblox.client) | ForEach-Object { "  " + $_ }
"--- confirm apk staged ---"
"apk_bytes=[" + ((& $a -s $d shell stat -c %s /data/local/tmp/r.apk) -join '') + "]"
"--- install official with vending installer ---"
$r = (& $a -s $d shell pm install -r -i com.android.vending /data/local/tmp/r.apk 2>&1) -join ' '
"  " + $r.Substring(0, [Math]::Min(200, $r.Length))
"--- verify ---"
(& $a -s $d shell pm list packages -i com.roblox.client) | ForEach-Object { "  " + $_ }
(& $a -s $d shell dumpsys package com.roblox.client | Select-String 'versionName|installerPackageName|longVersionCode') | Select-Object -First 4 | ForEach-Object { "  " + $_.Line.Trim() }
