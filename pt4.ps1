$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
for ($i = 1; $i -le 5; $i++) {
    & $adm -s $d shell input swipe 563 900 563 984 500 2>&1 | Out-Null
    Start-Sleep -Milliseconds 1500
}
Start-Sleep -Seconds 2
& $adm -s $d shell screencap -p /sdcard/y2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y2.png 'C:\px-signup\shots\py2.png' 2>&1 | Out-Null
"done"
