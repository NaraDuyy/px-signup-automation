$c = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\farm5d.ps1'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c; CurrentDirectory = 'C:\px-signup' } | Out-Null
'started_d'
