$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
& $adm connect $d 2>&1 | Out-Null
Start-Sleep -Seconds 8
& $adm -s $d shell screencap -p /sdcard/n2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/n2.png 'C:\px-signup\shots\pn2.png' 2>&1 | Out-Null
'png_b=' + (Get-Item 'C:\px-signup\shots\pn2.png').Length
