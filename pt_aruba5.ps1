$out = 'C:\px-signup\aruba5.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell settings put system accelerometer_rotation 0) 2>&1 | Out-Null
(& $a -s $d shell settings put system user_rotation 0) 2>&1 | Out-Null
(& $a -s $d shell am force-stop com.roblox.client) 2>&1 | Out-Null
Start-Sleep -Seconds 3
A ('rot=' + (((& $a -s $d shell settings get system user_rotation) 2>&1) -join '') + ' accel=' + (((& $a -s $d shell settings get system accelerometer_rotation) 2>&1) -join ''))
(& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) 2>&1 | Out-Null
Start-Sleep -Seconds 28
(& $a -s $d shell screencap -p /sdcard/rc.png) 2>&1 | Out-Null
(& $a -s $d pull /sdcard/rc.png 'C:\px-signup\shots\rc.png') 2>&1 | Out-Null
A ('rc_dims=' + ((& 'C:\Program Files\Python313\python.exe' -c "import struct;d=open(r'C:\px-signup\shots\rc.png','rb').read(33);print(struct.unpack('>II',d[16:24]))") -join ''))
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\ld_signup_os.ps1' -U ('ldzc' + (Get-Random -Minimum 1000000 -Maximum 9999999)) -P ('Mn' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'ak') -Idx 2 -ProxyPort 18080 2>&1 | Out-Null
A ('driver_rc=' + $LASTEXITCODE)
A '--- log ---'
A (((Get-Content 'C:\px-signup\pt20_2.out' -Tail 14 -ErrorAction SilentlyContinue)) -join "`r`n")
A '--- shots ---'
A (((Get-ChildItem 'C:\px-signup\shots\os2_*.png' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }) -join "`r`n"))
(Get-Content $out -Raw)
