$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input tap 360 284 2>&1 | Out-Null
Start-Sleep -Seconds 4
& $adm -s $d shell screencap -p /sdcard/g0.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g0.png 'C:\px-signup\shots\pg0.png' 2>&1 | Out-Null
& $adm -s $d shell input swipe 563 1060 563 650 120 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/g1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g1.png 'C:\px-signup\shots\pg1.png' 2>&1 | Out-Null
"done"
