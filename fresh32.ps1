$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
"model=" + (((& $adm -s $d shell getprop ro.product.model 2>&1) -join '').Trim())
"ro.sf=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
$inst = (& $adm -s $d shell "pm list packages | grep roblox" 2>&1) -join ' '
"pkgs=" + $inst.Trim()
if ($inst -match 'roblox') {
    "already installed"
} else {
    & $adm -s $d shell pm disable-user com.android.coreservice 2>&1 | Out-Null
    $o = (& $adm -s $d install -r -i com.android.vending 'C:\px-signup\roblox_full.apk' 2>&1) -join ' '
    "install=" + $o.Trim()
}
& $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 45
& $adm -s $d shell screencap -p /sdcard/f32.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/f32.png 'C:\px-signup\shots\f32.png' 2>&1 | Out-Null
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\f32.png')
"png=" + $img.Width + "x" + $img.Height
$img.Dispose()
$o = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
$m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+)')
"app=$($m.Groups[1].Value)x$($m.Groups[2].Value) rot=$($m.Groups[3].Value)"
