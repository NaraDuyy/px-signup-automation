$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input tap 360 657 2>&1 | Out-Null
Start-Sleep -Seconds 25
& $adm -s $d shell screencap -p /sdcard/k4.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/k4.png 'C:\px-signup\shots\pk4.png' 2>&1 | Out-Null
"continue2_done"
