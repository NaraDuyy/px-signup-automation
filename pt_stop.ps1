$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
# 1) stop all stray workers and relays
Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'relay_aw\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'run_batch4|ld_signup' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
'workers_cleared=1'
# 2) quit every instance so modifications apply on a cold boot
$rows = & $ld list2 2>&1
$idx = @()
foreach ($r in $rows) {
    if ($r -match '^\s*\d+,') { $idx += [int](($r -split ',')[0]) }
}
'slots=' + ($idx -join ',')
foreach ($i in $idx) { & $ld quit --index $i 2>&1 | Out-Null }
Start-Sleep -Seconds 12
# 3) capacity
$d = Get-PSDrive C
'disk_free_gb=' + [math]::Round($d.Free / 1GB, 1)
$os = Get-CimInstance Win32_OperatingSystem
'ram_free_gb=' + [math]::Round($os.FreePhysicalMemory / 1MB, 1)
'boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
'adb_devices=' + (((& $adm devices 2>&1) | Where-Object { $_ -match '127\.0\.0\.1' } | Measure-Object).Count)
