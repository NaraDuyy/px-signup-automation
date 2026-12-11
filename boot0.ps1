$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$i = 0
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
if ($ok) {
    "dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    "cfg=" + ((Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian0.config' -Raw) -replace "`r?`n", ' ').Trim()
}
