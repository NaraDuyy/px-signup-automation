$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 32
$d = "127.0.0.1:" + (5555 + 2 * $i)
& $ld reboot --index $i 2>&1 | Out-Null
Start-Sleep -Seconds 20
$ok = $false
for ($t = 0; $t -lt 24; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    $b = ((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()
    if ($b -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "ro.sf=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "persist=" + (((& $adm -s $d shell getprop persist.sys.lcd_density 2>&1) -join '').Trim())
    & $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
    Start-Sleep -Seconds 3
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 45
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\g32.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\g32.png')
    "png=" + $img.Width + "x" + $img.Height
    $img.Dispose()
    $o = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
    $m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+), density (\d+)')
    "app=$($m.Groups[1].Value)x$($m.Groups[2].Value) rot=$($m.Groups[3].Value) dpi=$($m.Groups[4].Value)"
}
