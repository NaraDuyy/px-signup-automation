$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $adm connect $d 2>&1 | Out-Null
"size_before=" + (((& $adm -s $d shell wm size 2>&1) -join '').Trim())
& $adm -s $d shell wm size 720x1280 2>&1 | Out-Null
& $adm -s $d shell wm density 320 2>&1 | Out-Null
& $adm -s $d shell pm disable-user com.android.coreservice 2>&1 | Out-Null
"size_after=" + (((& $adm -s $d shell wm size 2>&1) -join '').Trim())
"dens_after=" + (((& $adm -s $d shell wm density 2>&1) -join '').Trim())
$out = & $adm -s $d install -r -i com.android.vending 'C:\px-signup\roblox_full.apk' 2>&1
"install=" + (($out -join ' ').Trim())
"ver=" + (((& $adm -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName') -join '').Trim())
"inst=" + (((& $adm -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'installerPackageName') -join '').Trim())
