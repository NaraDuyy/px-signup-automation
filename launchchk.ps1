$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
& $adm connect $d 2>&1 | Out-Null
'pkgs=' + (((& $adm -s $d shell "pm list packages | grep roblox" 2>&1) -join ' ').Trim())
'launch=' + (((& $adm -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash 2>&1) -join ' ').Trim())
Start-Sleep -Seconds 25
'focus=' + (((& $adm -s $d shell "dumpsys window | grep -m1 mCurrentFocus" 2>&1) -join ' ').Trim())
'crash=' + (((& $adm -s $d logcat -d -t 400 2>&1 | Select-String 'FATAL|AndroidRuntime|force-stop' | Select-Object -Last 3) -join ' | ').Trim())
