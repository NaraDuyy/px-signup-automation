$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
Start-Sleep -Seconds 40
'boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
'row20=' + (((& $ld list2 2>&1) | Where-Object { $_ -match '^20,' }))
'cmd=' + (((Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | Select-Object -First 1).CommandLine) -replace '\s+', ' ')
& $adm connect 127.0.0.1:5595 2>&1 | Out-Null
'boot=' + (((& $adm -s 127.0.0.1:5595 shell getprop sys.boot_completed 2>&1) -join '').Trim())
'devs=' + (((& $adm devices 2>&1) | Where-Object { $_ -match '127\.0\.0\.1' } | ForEach-Object { ($_ -split '\s+')[0] }) -join ' ')
