$out = 'C:\px-signup\rot1.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$py = 'C:\Program Files\Python313\python.exe'
A ('cfg_rot=[' + (((Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' | Select-String -Pattern 'rotat' -CaseSensitive:$false | ForEach-Object { $_.Line.Trim() }) -join ' ; ')) + ']')
A ('setting_user_rot=' + (((& $a -s $d shell settings get system user_rotation) -join '')))
A ('setting_accel=' + (((& $a -s $d shell settings get system accelerometer_rotation) -join '')))
A ('disp=' + (((& $a -s $d shell dumpsys window displays | Select-String 'rotation=' | Select-Object -First 1) -join '').Trim()))
(& $a -s $d shell settings put system accelerometer_rotation 0) 2>&1 | Out-Null
(& $a -s $d shell settings put system user_rotation 0) 2>&1 | Out-Null
(& $a -s $d shell wm size 720x1280) 2>&1 | Out-Null
Start-Sleep -Seconds 3
A ('after_wm=' + (((& $a -s $d shell wm size) -join '')))
(& $a -s $d shell screencap -p /sdcard/r3.png) 2>&1 | Out-Null
(& $a -s $d pull /sdcard/r3.png 'C:\px-signup\shots\r3.png') 2>&1 | Out-Null
A ('dims=' + (((& $py -c "import struct;d=open(r'C:\px-signup\shots\r3.png','rb').read(33);print(struct.unpack('>II',d[16:24]))") -join '')))
A ('disp2=' + (((& $a -s $d shell dumpsys window displays | Select-String 'rotation=' | Select-Object -First 1) -join '').Trim()))
(Get-Content $out -Raw)
