$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
"idx2_model=" + (((& $adm -s 127.0.0.1:5559 shell getprop ro.product.model 2>&1) -join '').Trim())
"idx2_brand=" + (((& $adm -s 127.0.0.1:5559 shell getprop ro.product.manufacturer 2>&1) -join '').Trim())
$i = 20
& $ld quit --index $i 2>&1 | Out-Null
Start-Sleep -Seconds 10
& $ld modify --index $i --model ASUS_Z01QD --manufacturer asus 2>&1 | ForEach-Object { "mod_out=$_" }
Start-Sleep -Seconds 3
$cfg = Get-Content "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config" -Raw
"cfg_model=" + [regex]::Match($cfg, '"propertySettings\.phoneModel"\s*:\s*"([^"]*)"').Groups[1].Value
"cfg_manu=" + [regex]::Match($cfg, '"propertySettings\.phoneManufacturer"\s*:\s*"([^"]*)"').Groups[1].Value
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$d = '127.0.0.1:5595'
$ok = $false
for ($t = 0; $t -lt 24; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "model=" + (((& $adm -s $d shell getprop ro.product.model 2>&1) -join '').Trim())
    "ro.sf=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    $o = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
    $m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+)')
    "app=$($m.Groups[1].Value)x$($m.Groups[2].Value) rot=$($m.Groups[3].Value)"
    & $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
    Start-Sleep -Seconds 3
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 40
    & $adm -s $d shell screencap -p /sdcard/m.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/m.png 'C:\px-signup\shots\asus20.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\asus20.png')
    "png=" + $img.Width + "x" + $img.Height
    $img.Dispose()
}
