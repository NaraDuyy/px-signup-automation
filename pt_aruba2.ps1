$out = 'C:\px-signup\aruba2.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell wm size 720x1280) 2>&1 | Out-Null
(& $a -s $d shell wm density 320) 2>&1 | Out-Null
Start-Sleep -Seconds 2
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' / ' + ((& $a -s $d shell wm density 2>&1) -join '')))
A ('ver=' + (((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) -join '')))
(& $a -s $d shell pm disable-user --user 0 com.android.coreservice) 2>&1 | Out-Null
(& $a -s $d shell pm disable-user --user 0 amirz.rootless.nexuslauncher) 2>&1 | Out-Null
Remove-Item 'C:\px-signup\shots\os2_*.png' -Force -ErrorAction SilentlyContinue
$u = 'ldzar' + (Get-Random -Minimum 10000 -Maximum 99999)
$pw = 'Ar' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'zq'
Add-Content 'C:\px-signup\ld_accounts_os.txt' ($u + ' ' + $pw)
A ("run user=$u idx=2 port=18080")
$o = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\ld_signup_os.ps1' -U $u -P $pw -Idx 2 -ProxyPort 18080 2>&1 | Out-String
A ('driver_rc=' + $LASTEXITCODE)
A ('--- log ---')
A (((Get-Content 'C:\px-signup\pt20_2.out' -Tail 25 -ErrorAction SilentlyContinue)) -join "`r`n")
A '--- shots ---'
A (((Get-ChildItem 'C:\px-signup\shots\os2_*.png' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }) -join "`r`n"))
A ('relay_exit=' + (((& C:\Windows\System32\curl.exe -s -m 20 -x 'http://127.0.0.1:18080' https://api.ipify.org) 2>&1) -join ''))
(Get-Content $out -Raw)
