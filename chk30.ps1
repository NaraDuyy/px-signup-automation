$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $adm connect 127.0.0.1:5615 2>&1 | Out-Null
'boot=' + (((& $adm -s 127.0.0.1:5615 shell getprop sys.boot_completed 2>&1) -join '').Trim())
'pkg=' + (((& $adm -s 127.0.0.1:5615 shell "pm list packages | grep roblox" 2>&1) -join '').Trim())
$dd = (& $adm -s 127.0.0.1:5615 shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
'disp=' + $dd
