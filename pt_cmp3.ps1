$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
Add-Type -AssemblyName System.Drawing
$res = @()
foreach ($i in @(2, 20, 12)) {
    $dev = '127.0.0.1:' + (5555 + (2 * $i))
    & $adm connect $dev 2>&1 | Out-Null
    & $adm -s $dev shell am force-stop com.roblox.client 2>&1 | Out-Null
    Start-Sleep -Seconds 2
    & $adm -s $dev shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash 2>&1 | Out-Null
    Start-Sleep -Seconds 30
    $dd = (& $adm -s $dev shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
    $app = [regex]::Match([string]$dd, 'app (\d+) x (\d+)')
    $rot = [regex]::Match([string]$dd, 'rotation (\d+)')
    $wms = ((& $adm -s $dev shell wm size 2>&1) -join ' ').Trim()
    $rosf = ((& $adm -s $dev shell getprop ro.sf.lcd_density 2>&1) -join '').Trim()
    & $adm -s $dev shell screencap -p /sdcard/x.png 2>&1 | Out-Null
    & $adm -s $dev pull /sdcard/x.png ("C:\px-signup\shots\x$i.png") 2>&1 | Out-Null
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\x$i.png")
    $res += ('idx=' + $i + ' app=' + $app.Groups[1].Value + 'x' + $app.Groups[2].Value + ' rot=' + $rot.Groups[1].Value + ' rosf=' + $rosf + ' png=' + $img.Width + 'x' + $img.Height + ' wms=' + $wms)
    $img.Dispose()
}
$res
