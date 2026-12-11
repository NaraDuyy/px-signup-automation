$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
for ($i = 0; $i -lt 19; $i++) {
    (& $a -s $d shell input swipe 950 400 950 620 700) | Out-Null
    Start-Sleep -Milliseconds 500
}
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/s4.png) | Out-Null
(& $a -s $d pull /sdcard/s4.png C:\px-signup\shots\s4.png) 2>&1 | Out-Null
"shot4=" + (Test-Path 'C:\px-signup\shots\s4.png')
