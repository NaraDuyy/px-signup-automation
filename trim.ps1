$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$keep = @(13, 14, 15, 16, 17)
foreach ($i in 0..12) {
    (& $lc quit --index $i) | Out-Null
}
Start-Sleep -Seconds 6
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'")) {
    $hit = $false
    foreach ($i in 0..12) { if ($p.CommandLine -match ("leidian" + $i + "(\D|$)")) { $hit = $true } }
    if ($hit) { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
}
Start-Sleep -Seconds 5
'boxes=' + (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
'devs=' + ((((& $a devices) -join ' ').Trim() -replace '\s+', ' '))
'--- list2 ---'
(& $lc list2) -join "`n"
