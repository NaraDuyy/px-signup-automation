param([string]$s = '127.0.0.1:5557')
$ErrorActionPreference = 'Continue'
$adb = 'C:\px-signup\platform-tools\adb.exe'
$a = 'C:\px-signup\x_base.apk'
$b = 'C:\px-signup\x_v7a.apk'
'serial=' + $s
& $adb -P 5038 -s $s shell am force-stop com.roblox.client
& $adb -P 5038 -s $s push $a /data/local/tmp/x_base.apk | Out-Null
& $adb -P 5038 -s $s push $b /data/local/tmp/x_v7a.apk | Out-Null
$sa = (Get-Item $a).Length
$sb = (Get-Item $b).Length
$total = $sa + $sb
$c = (& $adb -P 5038 -s $s shell pm install-create -r -i com.android.vending -S $total 2>&1) -join ' '
'create=' + $c
$m = [regex]::Match($c, '\[(\d+)\]')
$sid = $m.Groups[1].Value
if (-not $sid) { 'no session'; exit 1 }
'w1=' + ((& $adb -P 5038 -s $s shell pm install-write -S $sa $sid base.apk /data/local/tmp/x_base.apk 2>&1) -join ' ')
'w2=' + ((& $adb -P 5038 -s $s shell pm install-write -S $sb $sid split_v7a.apk /data/local/tmp/x_v7a.apk 2>&1) -join ' ')
'commit=' + ((& $adb -P 5038 -s $s shell pm install-commit $sid 2>&1) -join ' ')
(& $adb -P 5038 -s $s shell dumpsys package com.roblox.client 2>&1) | Select-String -Pattern 'versionName|versionCode' | Select-Object -First 3 | ForEach-Object { $_.Line.Trim() }
