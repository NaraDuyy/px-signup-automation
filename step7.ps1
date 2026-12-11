$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
function Snap($tag) {
    (& $a -s $d shell screencap -p "/sdcard/$tag.png") | Out-Null
    (& $a -s $d pull "/sdcard/$tag.png" "C:\px-signup\shots\$tag.png") 2>&1 | Out-Null
    "$tag=" + (Test-Path "C:\px-signup\shots\$tag.png")
}
(& $a -s $d shell input swipe 640 510 640 512 120) | Out-Null
Start-Sleep -Seconds 4
Snap 'a1'
(& $a -s $d shell input touchscreen tap 640 508) | Out-Null
Start-Sleep -Seconds 4
Snap 'a2'
(& $a -s $d shell input keyevent 66) | Out-Null
Start-Sleep -Seconds 4
Snap 'a3'
