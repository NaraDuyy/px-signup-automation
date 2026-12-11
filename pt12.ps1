$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input tap 43 69 2>&1 | Out-Null
Start-Sleep -Seconds 5
& $adm -s $d shell screencap -p /sdcard/k3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/k3.png 'C:\px-signup\shots\pk3.png' 2>&1 | Out-Null
& $adm -s $d shell screencap -p /sdcard/k3b.png 2>&1 | Out-Null
"skipped"
