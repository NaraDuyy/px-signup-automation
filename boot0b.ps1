$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 0
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$found = ''
for ($t = 0; $t -lt 30; $t++) {
    Start-Sleep -Seconds 10
    $devs = (& $adm devices 2>&1)
    $cand = $devs | Where-Object { $_ -match '127\.0\.0\.1:55\d\d' } | ForEach-Object { ($_ -split "`t")[0] }
    foreach ($c in $cand) {
        $b = ((& $adm -s $c shell getprop sys.boot_completed 2>&1) -join '').Trim()
        if ($b -eq '1') {
            $m = ((& $adm -s $c shell getprop ro.product.model 2>&1) -join '').Trim()
            if ($m -match 'LDPlayer|leidian|0$' -or $true) { }
        }
    }
    & $adm connect 127.0.0.1:5555 2>&1 | Out-Null
    if ((((& $adm -s 127.0.0.1:5555 shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $found = '5555'; break }
}
"idx0_boot=" + ($found -ne '')
if ($found) {
    "dpi=" + (((& $adm -s 127.0.0.1:5555 shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s 127.0.0.1:5555 shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
} else {
    "boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue) | Measure-Object).Count
    "devices=" + (((& $adm devices 2>&1) -join ' ').Trim())
}
