$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$cred = (Get-Content 'C:\px-signup\vp_new.txt' -Raw).Trim()
$user, $pw = $cred.Split(':', 2)
$lines = @()
foreach ($s in 'sess01', 'sess02', 'sess03') {
    $lines += ($user + '-session-' + $s + ':' + $pw + '@na-dc.vaultproxies.com:10808')
}
Set-Content 'C:\px-signup\nettify.txt' -Value $lines -Encoding ASCII
"pool_lines=" + (Get-Content 'C:\px-signup\nettify.txt').Count
"line1_session=" + ((Get-Content 'C:\px-signup\nettify.txt')[0] -split '@')[0].Split('-')[-1]
& $adm connect 127.0.0.1:5561 2>&1 | Out-Null
"pkg_rb3=" + (((& $adm -s 127.0.0.1:5561 shell pm list packages com.roblox.client 2>&1) -join '').Trim())
"ver_rb3=" + (((& $adm -s 127.0.0.1:5561 shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName') -join '').Trim())
"size_rb3=" + (((& $adm -s 127.0.0.1:5561 shell wm size 2>&1) -join '').Trim())
"dens_rb3=" + (((& $adm -s 127.0.0.1:5561 shell wm density 2>&1) -join '').Trim())
"pkg_rb2=" + (((& $adm -s 127.0.0.1:5559 shell pm list packages com.roblox.client 2>&1) -join '').Trim())
