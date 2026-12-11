$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 31
$p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
$raw = Get-Content $p -Raw
if ($raw -notmatch 'basicSettings\.adbDebug') {
    $raw = $raw.TrimEnd().TrimEnd('}').TrimEnd() + ', "basicSettings.adbDebug": 1' + "`r`n}"
    Set-Content $p -Value $raw -Encoding ASCII
    "patched"
} else { "present" }
& $ld quit --index $i 2>&1 | Out-Null
Start-Sleep -Seconds 8
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$d = "127.0.0.1:" + (5555 + 2 * $i)
$ok = $false
for ($t = 0; $t -lt 24; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 35
    & $adm -s $d shell screencap -p /sdcard/f.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/f.png 'C:\px-signup\shots\fc31b.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\fc31b.png')
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
