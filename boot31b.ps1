$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 31
$d = "127.0.0.1:" + (5555 + 2 * $i)
& $adm connect $d 2>&1 | Out-Null
$procs = Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'leidian31' }
"procs31=" + ($procs | Measure-Object).Count
if ($procs) { $procs | ForEach-Object { "  pid=$($_.ProcessId)" } }
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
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
} else {
    "boxes_now=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue) | Measure-Object).Count
}
