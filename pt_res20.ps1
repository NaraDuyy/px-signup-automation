$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 20
& $ld quit --index $i 2>&1 | Out-Null
Start-Sleep -Seconds 8
'before=' + (((& $ld list2 2>&1) | Where-Object { $_ -match "^$i," }) -split ',')[7..9] -join 'x'
$out = (& $ld modify --index $i --resolution 1280,720,320 2>&1) -join ' '
'modify_rc_out=' + $out
Start-Sleep -Seconds 3
'after=' + ((((& $ld list2 2>&1) | Where-Object { $_ -match "^$i," }) -split ',')[7..9] -join 'x')
& $ld launch --index $i 2>&1 | Out-Null
$ok = $false
for ($k = 0; $k -lt 40; $k++) {
    Start-Sleep -Seconds 6
    & $adm connect 127.0.0.1:5595 2>&1 | Out-Null
    $b = (& $adm -s 127.0.0.1:5595 shell getprop sys.boot_completed 2>&1) -join ''
    if ($b.Trim() -eq '1') { $ok = $true; break }
}
'boot=' + $ok + ' tries=' + $k
if ($ok) {
    $dd = (& $adm -s 127.0.0.1:5595 shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
    'disp=' + $dd
    'wm=' + (((& $adm -s 127.0.0.1:5595 shell wm size 2>&1) -join ' ').Trim())
    & $adm -s 127.0.0.1:5595 shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s 127.0.0.1:5595 pull /sdcard/g.png 'C:\px-signup\shots\g20.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\g20.png')
    'png=' + $img.Width + 'x' + $img.Height
    $img.Dispose()
}
