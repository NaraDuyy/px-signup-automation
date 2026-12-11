$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input swipe 561 870 561 1080 900 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/y2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y2.png 'C:\px-signup\shots\y2.png' 2>&1 | Out-Null
& $adm -s $d shell input swipe 561 870 561 1080 900 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell screencap -p /sdcard/y3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y3.png 'C:\px-signup\shots\y3.png' 2>&1 | Out-Null
"saved"
