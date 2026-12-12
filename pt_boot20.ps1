$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
Set-Content 'C:\px-signup\instances.txt' -Value '20' -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 3
& schtasks /run /tn px_cycle 2>&1 | Out-Null
'ran=1'
$ok = $false
for ($k = 0; $k -lt 30; $k++) {
    Start-Sleep -Seconds 6
    & $adm connect 127.0.0.1:5595 2>&1 | Out-Null
    $b = (& $adm -s 127.0.0.1:5595 shell getprop sys.boot_completed 2>&1) -join ''
    if ($b.Trim() -eq '1') { $ok = $true; break }
}
'boot=' + $ok + ' after=' + ($k * 6) + 's boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
if ($ok) {
    $dd = (& $adm -s 127.0.0.1:5595 shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
    'disp=' + $dd
    'rosf=' + (((& $adm -s 127.0.0.1:5595 shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    & $adm -s 127.0.0.1:5595 shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s 127.0.0.1:5595 pull /sdcard/g.png 'C:\px-signup\shots\g20.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\g20.png')
    'png=' + $img.Width + 'x' + $img.Height + ' b=' + (Get-Item 'C:\px-signup\shots\g20.png').Length
    $img.Dispose()
}
