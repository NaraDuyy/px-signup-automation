$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell screencap -p /sdcard/land.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/land.png 'C:\px-signup\shots\land32.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\land32.png')
'png=' + $img.Width + 'x' + $img.Height + ' b=' + (Get-Item 'C:\px-signup\shots\land32.png').Length
$img.Dispose()
& $adm -s $d shell "dumpsys activity activities | grep -m1 mResumedActivity" 2>&1 | Out-Null
'focus=' + (((& $adm -s $d shell "dumpsys window | grep -m1 mCurrentFocus" 2>&1) -join ' ').Trim())
