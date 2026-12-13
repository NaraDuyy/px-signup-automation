$ErrorActionPreference = 'SilentlyContinue'
foreach ($s in 1..5) {
    (& schtasks /end /tn "slot$s") | Out-Null
    Start-Sleep -Seconds 2
}
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'slot\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3
foreach ($s in 1..5) { (& schtasks /run /tn "slot$s") | Out-Null; 'run slot' + $s }
Start-Sleep -Seconds 200
'--- state ---'
'boxes=' + (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
'devs=' + ((((& 'C:\LDPlayer\LDPlayer9\adb.exe' devices) -join ' ').Trim() -replace '\s+', ' '))
foreach ($i in 13..17) {
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (Test-Path $cfg) {
        $m = (Select-String -Path $cfg -Pattern 'memorySize|cpuCount' | ForEach-Object { $_.Line.Trim() }) -join ' '
        'idx' + $i + ': ' + $m
    }
}
'slots=' + (@(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'slot\.ps1' }).Count)
