$p = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'"
$s = @()
foreach ($x in $p) { if ($x.CommandLine -match 'slot\.ps1') { $s += ($x.CommandLine -split '-Slot ')[-1] } }
'slots=' + ($s -join ',')
'boxes=' + (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
'devs=' + (((& 'C:\LDPlayer\LDPlayer9\adb.exe' devices) -join ' ').Trim() -replace '\s+', ' ')
'csv_rows=' + (@(Get-Content 'C:\px-signup\farm_loop.csv' | Measure-Object).Count - 1)
'--- log tails ---'
foreach ($i in 8, 9, 10, 11, 12) {
    $lg = "C:\px-signup\ld_signup_$i.log"
    if (Test-Path $lg) { 'idx' + $i + ': ' + (((Get-Content $lg -Tail 3)) -join ' | ') }
}
