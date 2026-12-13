Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'farm5b\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
$c = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\farm5c.ps1'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c; CurrentDirectory = 'C:\px-signup' } | Out-Null
'started_c'
