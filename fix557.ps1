$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $adm disconnect 127.0.0.1:5557 2>&1 | Out-Null
& $adm connect 127.0.0.1:5557 2>&1
Start-Sleep -Seconds 3
"devs=" + (((& $adm devices) -join ' ') -replace '\s+', ' ')
"boot=" + (((& $adm -s 127.0.0.1:5557 shell getprop sys.boot_completed 2>&1) -join '').Trim())
