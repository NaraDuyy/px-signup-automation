$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
function Shot($t) {
    (& $a -s $d shell screencap -p "/sdcard/$t.png") | Out-Null
    (& $a -s $d pull "/sdcard/$t.png" "C:\px-signup\shots\$t.png") 2>&1 | Out-Null
}
(& $a -s $d shell input tap 640 426) | Out-Null
Start-Sleep -Seconds 7
Shot 'h0'
(& $a -s $d shell input swipe 640 402 640 402 900) | Out-Null
Start-Sleep -Seconds 7
Shot 'h1'
"h0=" + (Get-Item 'C:\px-signup\shots\h0.png').Length + " h1=" + (Get-Item 'C:\px-signup\shots\h1.png').Length
