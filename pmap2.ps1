$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
# swipe down on year wheel (earlier years) 6x
for ($k = 0; $k -lt 6; $k++) {
    & $adm -s $d shell input swipe 561 750 561 1000 300 2>&1 | Out-Null
    Start-Sleep -Milliseconds 600
}
Start-Sleep -Seconds 2
& $adm -s $d shell screencap -p /sdcard/y1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y1.png 'C:\px-signup\shots\y1.png' 2>&1 | Out-Null
"saved"
