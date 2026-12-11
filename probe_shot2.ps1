$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
& $a -s $d shell wm size 720x1280 | Out-Null
& $a -s $d shell wm density 320 | Out-Null
Start-Sleep -Seconds 3
"size_now=" + ((& $a -s $d shell wm size) -join '')
"density_now=" + ((& $a -s $d shell wm density) -join '')
& $a -s $d shell am force-stop com.roblox.client | Out-Null
Start-Sleep -Seconds 2
& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Select-Object -Last 2 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 20
& $a -s $d shell screencap -p /sdcard/s3.png | Out-Null
& $a -s $d pull /sdcard/s3.png 'C:\px-signup\s3.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\s3.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
"--- recent app log ---"
& $a -s $d logcat -d -t 40 2>&1 | Select-String -Pattern 'roblox|Roblox|FATAL|crash|Exception' | Select-Object -First 12 | ForEach-Object { "  " + $_.Line }
