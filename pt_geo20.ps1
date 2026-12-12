$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
$dd = (& $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
'disp=' + [regex]::Match([string]$dd, 'app \d+ x \d+.*?rotation \d+').Value
'rosf=' + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
'wm=' + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
'wmden=' + (((& $adm -s $d shell wm density 2>&1) -join ' ').Trim())
& $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\g20b.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\g20b.png')
'png=' + $img.Width + 'x' + $img.Height + ' b=' + (Get-Item 'C:\px-signup\shots\g20b.png').Length
$img.Dispose()
