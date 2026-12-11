$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
for ($i = 1; $i -le 9; $i++) {
    & $adm -s $d shell input swipe 563 950 563 700 100 2>&1 | Out-Null
    Start-Sleep -Milliseconds 700
}
Start-Sleep -Seconds 2
& $adm -s $d shell screencap -p /sdcard/y1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y1.png 'C:\px-signup\shots\py1.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\py1.png')
"py1=$($img.Width)x$($img.Height) bytes=$((Get-Item 'C:\px-signup\shots\py1.png').Length)"
$img.Dispose()
