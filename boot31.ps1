$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 31
$port = 5555 + 2 * $i
$d = "127.0.0.1:$port"
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$ok = $false
for ($t = 0; $t -lt 30; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok port=$port"
"devices:" + (((& $adm devices 2>&1) -join ' ').Trim())
if ($ok) {
    "dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "model=" + (((& $adm -s $d shell getprop ro.product.model 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 32
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\fc31.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\fc31.png')
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
