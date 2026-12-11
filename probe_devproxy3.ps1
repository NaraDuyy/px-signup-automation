$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input keyevent 3) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Start-Sleep -Seconds 25
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/p2.png) | Out-Null
(& $a -s $d pull /sdcard/p2.png 'C:\px-signup\p2.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\p2.png').Length
"--- http trace ---"
(& $a -s $d logcat -d -t 400) | Select-String -Pattern 'HttpResponse|HttpRequest|proxy' | Select-Object -Last 8 | ForEach-Object { "  " + $_.Line }
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 8 | ForEach-Object { "  " + $_ }
