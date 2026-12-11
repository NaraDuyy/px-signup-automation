$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"--- errors/engine ---"
(& $a -s $d logcat -d -t 500) | Select-String -Pattern 'HttpTraceError|E/|FATAL|Splash|Startup|LuaApp|render|GL' | Select-Object -Last 12 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(170, $_.Line.Length)) }
"--- screenshot after wait ---"
Start-Sleep -Seconds 40
(& $a -s $d shell screencap -p /sdcard/e3.png) | Out-Null
(& $a -s $d pull /sdcard/e3.png 'C:\px-signup\e3.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\e3.png').Length
"relay_lines=" + ((Get-Content 'C:\px-signup\relay.log').Count)
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
