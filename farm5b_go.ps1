Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'farm5.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
foreach ($t in (schtasks /query /fo csv | ConvertFrom-Csv | Where-Object { $_.TaskName -like '*ldboot99999*' })) { schtasks /delete /tn $t.TaskName /f | Out-Null }
$c = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\farm5b.ps1'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c; CurrentDirectory = 'C:\px-signup' } | Out-Null
'started_b'
