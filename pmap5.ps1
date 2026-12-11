$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input swipe 561 950 561 700 100 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/z3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/z3.png 'C:\px-signup\shots\z3.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 561 960 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/z4.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/z4.png 'C:\px-signup\shots\z4.png' 2>&1 | Out-Null
"saved"
