$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
for ($i = 0; $i -lt 21; $i++) {
    (& $a -s $d shell input swipe 950 240 950 300 650) | Out-Null
    Start-Sleep -Milliseconds 350
}
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/j0.png) | Out-Null
(& $a -s $d pull /sdcard/j0.png C:\px-signup\shots\j0.png) 2>&1 | Out-Null
(& $a -s $d shell input swipe 640 510 640 510 900) | Out-Null
Start-Sleep -Seconds 7
(& $a -s $d shell screencap -p /sdcard/j1.png) | Out-Null
(& $a -s $d pull /sdcard/j1.png C:\px-signup\shots\j1.png) 2>&1 | Out-Null
"j0=" + (Get-Item 'C:\px-signup\shots\j0.png').Length + " j1=" + (Get-Item 'C:\px-signup\shots\j1.png').Length
