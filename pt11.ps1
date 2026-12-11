$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input swipe 360 227 366 234 9000 2>&1 | Out-Null
Start-Sleep -Seconds 6
& $adm -s $d shell screencap -p /sdcard/k2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/k2.png 'C:\px-signup\shots\pk2.png' 2>&1 | Out-Null
"hold_done"
