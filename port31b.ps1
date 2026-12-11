Get-Process VBoxManage -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$p = Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'leidian31' } | Select-Object -First 1
if (-not $p) { "no leidian31 process"; exit }
"pid=$($p.ProcessId) vm=" + ($p.CommandLine -replace '.*--startvm\s+(\S+).*', '$1')
$ports = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.OwningProcess -eq $p.ProcessId } | ForEach-Object { $_.LocalPort } | Sort-Object -Unique
"ports=" + ($ports -join ',')
foreach ($pt in $ports) {
    $d = "127.0.0.1:$pt"
    & $adm connect $d 2>&1 | Out-Null
    $b = ((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()
    "  $pt boot=$b"
    if ($b -eq '1') {
        "  dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
        $disp = (& $adm -s $d shell dumpsys window displays 2>&1 | Where-Object { $_ -match 'cur=' } | Select-Object -First 1)
        "  disp=$disp"
        & $adm -s $d shell screencap -p /sdcard/q.png 2>&1 | Out-Null
        & $adm -s $d pull /sdcard/q.png 'C:\px-signup\shots\q31.png' 2>&1 | Out-Null
        Add-Type -AssemblyName System.Drawing
        $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\q31.png'); "  png=$($img.Width)x$($img.Height)"; $img.Dispose()
    }
}
