"procs=" + ((Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'run_batch4|ld_signup' } | Measure-Object).Count)
"orch=" + ((Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'x_fleet\.ps1' } | Measure-Object).Count)
"relays=" + ((Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -ge 18080 -and $_.LocalPort -le 18100 } | Measure-Object).Count)
"devs:"
& 'C:\LDPlayer\LDPlayer9\adb.exe' devices
