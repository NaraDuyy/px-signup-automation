$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
'done_ok=' + (((& $adm -s $d logcat -d -t 400 2>&1 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1) -join ' ').Trim())
& $adm -s $d shell input tap 360 488 2>&1 | Out-Null
Start-Sleep -Seconds 6
& $adm -s $d shell screencap -p /sdcard/n1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/n1.png 'C:\px-signup\shots\pn1.png' 2>&1 | Out-Null
'png_b=' + (Get-Item 'C:\px-signup\shots\pn1.png').Length
