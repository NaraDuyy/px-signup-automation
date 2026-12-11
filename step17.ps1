$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input swipe 640 378 640 378 900) | Out-Null
Start-Sleep -Seconds 6
(& $a -s $d shell screencap -p /sdcard/k0.png) | Out-Null
(& $a -s $d pull /sdcard/k0.png C:\px-signup\shots\k0.png) 2>&1 | Out-Null
for ($i = 0; $i -lt 12; $i++) {
    (& $a -s $d shell input swipe 950 400 950 620 700) | Out-Null
    Start-Sleep -Milliseconds 450
}
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/k1.png) | Out-Null
(& $a -s $d pull /sdcard/k1.png C:\px-signup\shots\k1.png) 2>&1 | Out-Null
"k0=" + (Get-Item 'C:\px-signup\shots\k0.png').Length + " k1=" + (Get-Item 'C:\px-signup\shots\k1.png').Length
