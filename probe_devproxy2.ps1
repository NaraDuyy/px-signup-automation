$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- ping host gw ---"
(& $a -s $d shell ping -c 2 -W 2 172.16.1.1 2>&1) | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
"--- app state ---"
(& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) | ForEach-Object { "  " + $_ }
(& $a -s $d shell screencap -p /sdcard/p1.png) | Out-Null
(& $a -s $d pull /sdcard/p1.png 'C:\px-signup\p1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\p1.png').Length
"--- recent http ---"
(& $a -s $d logcat -d -t 300) | Select-String -Pattern 'HttpResponse|proxy|Unable to resolve|SocketTimeout|ECONNREFUSED' | Select-Object -Last 8 | ForEach-Object { "  " + $_.Line }
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
