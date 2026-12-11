$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- current installer ---"
(& $a -s $d shell pm list packages -i com.roblox.client) | ForEach-Object { "  " + $_ }
"--- push apk ---"
(& $a -s $d push 'C:\px-signup\roblox_full.apk' /data/local/tmp/r.apk 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
"--- install with vending installer ---"
$r = (& $a -s $d shell pm install -r -i com.android.vending /data/local/tmp/r.apk 2>&1) -join ' '
"  " + $r.Substring(0, [Math]::Min(200, $r.Length))
"--- verify ---"
(& $a -s $d shell pm list packages -i com.roblox.client) | ForEach-Object { "  " + $_ }
(& $a -s $d shell dumpsys package com.roblox.client | Select-String 'versionName|installerPackageName') | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
