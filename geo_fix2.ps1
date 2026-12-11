$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
(& $adm -s $d shell wm size 1280x720 2>&1) | Out-Null
(& $adm -s $d shell wm density 320 2>&1) | Out-Null
Start-Sleep -Seconds 3
"size=" + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
"density=" + (((& $adm -s $d shell wm density 2>&1) -join ' ').Trim())
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 35
$f = 'C:\px-signup\shots\geo20b.png'
& $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g.png $f 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile($f)
"png=$($img.Width)x$($img.Height) bytes=$((Get-Item $f).Length)"
$img.Dispose()
