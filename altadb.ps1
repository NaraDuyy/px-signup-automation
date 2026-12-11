$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $adm -P 5038 connect 127.0.0.1:5557 2>&1
Start-Sleep -Seconds 3
"alt_devs=" + (((& $adm -P 5038 devices) -join ' ') -replace '\s+', ' ')
"alt_boot=" + (((& $adm -P 5038 -s 127.0.0.1:5557 shell getprop sys.boot_completed 2>&1) -join '').Trim())
"isrunning=" + (((& 'C:\LDPlayer\LDPlayer9\ldconsole.exe' isrunning --index 1 2>&1) -join '').Trim())
