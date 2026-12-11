$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
function Disp($port) {
    $d = "127.0.0.1:$port"
    & $adm connect $d 2>&1 | Out-Null
    $o = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
    $m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+), density (\d+)')
    "p$port app=$($m.Groups[1].Value)x$($m.Groups[2].Value) rot=$($m.Groups[3].Value) dpi=$($m.Groups[4].Value)"
}
Disp 5559
Disp 5595
$d = '127.0.0.1:5595'
& $adm -s $d shell wm size reset 2>&1 | Out-Null
& $adm -s $d shell wm density 320 2>&1 | Out-Null
& $adm -s $d shell settings put system accelerometer_rotation 1 2>&1 | Out-Null
& $adm -s $d shell settings put system user_rotation 0 2>&1 | Out-Null
Start-Sleep -Seconds 4
Disp 5595
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 40
& $adm -s $d shell screencap -p /sdcard/d320.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/d320.png 'C:\px-signup\shots\d320_20.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\d320_20.png')
"png=" + $img.Width + "x" + $img.Height
$img.Dispose()
Disp 5595
