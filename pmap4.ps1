$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input swipe 561 900 561 980 1200 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/z1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/z1.png 'C:\px-signup\shots\z1.png' 2>&1 | Out-Null
& $adm -s $d shell input swipe 561 980 561 900 1200 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/z2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/z2.png 'C:\px-signup\shots\z2.png' 2>&1 | Out-Null
"saved"
