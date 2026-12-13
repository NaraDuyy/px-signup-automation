$ErrorActionPreference = 'SilentlyContinue'
foreach ($s in 1, 2) {
    (& schtasks /end /tn "slot$s") | Out-Null
    Start-Sleep -Seconds 3
    (& schtasks /run /tn "slot$s") | Out-Null
    'restarted slot' + $s
}
Start-Sleep -Seconds 100
'slots:'
foreach ($x in (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'")) {
    if ($x.CommandLine -match 'slot\.ps1') {
        $m = [regex]::Match($x.CommandLine, '-Slot\s+(\d+)')
        '  pid=' + $x.ProcessId + ' slot=' + $m.Groups[1].Value + ' mins=' + [regex]::Match($x.CommandLine, '-Minutes\s+(\d+)').Groups[1].Value
    }
}
'boxes=' + (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
'devs=' + ((((& 'C:\LDPlayer\LDPlayer9\adb.exe' devices) -join ' ').Trim() -replace '\s+', ' '))
'--- csv tail ---'
((Import-Csv 'C:\px-signup\farm_loop.csv') | Select-Object -Last 5 | ForEach-Object { $_.ts + ' ' + $_.name + ' ' + $_.status + ' ' + $_.note }) -join "`n"
