$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
(& $adm -s $d shell wm size 720x1280 2>&1) | Out-Null
(& $adm -s $d shell wm density 320 2>&1) | Out-Null
$o = & $adm -s $d shell wm user-rotation lock 1 2>&1
"rotcmd=" + (($o -join ' ').Trim())
Start-Sleep -Seconds 5
"disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
& $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\geo20h.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\geo20h.png')
"png=$($img.Width)x$($img.Height)"
$img.Dispose()
