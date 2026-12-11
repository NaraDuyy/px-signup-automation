$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell input tap 360 1024 2>&1 | Out-Null
Start-Sleep -Seconds 10
& $adm -s $d shell screencap -p /sdcard/p3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/p3.png 'C:\px-signup\shots\pt3.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\pt3.png')
"pt3=$($img.Width)x$($img.Height) bytes=$((Get-Item 'C:\px-signup\shots\pt3.png').Length)"
$img.Dispose()
