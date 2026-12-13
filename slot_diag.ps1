$c1 = @(Import-Csv 'C:\px-signup\farm_loop.csv').Count
'rows_now=' + $c1
'slots:'
foreach ($x in (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'")) {
    if ($x.CommandLine -match 'slot\.ps1') {
        $m = [regex]::Match($x.CommandLine, '-Slot\s+(\d+)')
        '  pid=' + $x.ProcessId + ' slot=' + $m.Groups[1].Value
    }
}
'tasks:'
(& schtasks /query /fo csv) | ConvertFrom-Csv | Where-Object { $_.TaskName -match 'slot\d' } | ForEach-Object { '  ' + $_.TaskName + ' status=' + $_.Status + ' last=' + $_.'Last Result' + ' next=' + $_.'Next Run Time' }
Start-Sleep -Seconds 150
$c2 = @(Import-Csv 'C:\px-signup\farm_loop.csv').Count
'rows_after_150s=' + $c2 + ' delta=' + ($c2 - $c1)
'--- last 6 ---'
((Import-Csv 'C:\px-signup\farm_loop.csv') | Select-Object -Last 6 | ForEach-Object { $_.ts + ' ' + $_.name + ' ' + $_.status + ' ' + $_.note }) -join "`n"
'receiver_alive:'
foreach ($s in 1..5) {
    $p = 18080 + $s
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 8 -x ("http://127.0.0.1:" + $p) https://api.ipify.org) -join ''
    '  p' + $p + '=' + $ip
}
