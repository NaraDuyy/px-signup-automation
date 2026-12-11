param([int]$Index = 20)
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $ld quit --index $Index 2>&1 | Out-Null
Start-Sleep -Seconds 8
$p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$Index.config"
$raw = Get-Content $p -Raw
$raw = [regex]::Replace($raw, '"propertySettings\.phoneModel"\s*:\s*"[^"]*"', '"propertySettings.phoneModel": "auto"')
$raw = [regex]::Replace($raw, '"propertySettings\.phoneManufacturer"\s*:\s*"[^"]*"', '"propertySettings.phoneManufacturer": "auto"')
Set-Content $p -Value $raw -Encoding ASCII -NoNewline
"cfg=" + (($raw -replace "`r?`n", ' ').Trim())
Set-Content 'C:\px-signup\instances.txt' -Value $Index -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$d = "127.0.0.1:" + (5555 + 2 * $Index)
$ok = $false
for ($t = 0; $t -lt 28; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    "model=" + (((& $adm -s $d shell getprop ro.product.model 2>&1) -join '').Trim())
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 30
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\geo20j.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\geo20j.png")
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
