$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
$log = & $a -s $d logcat -d -t 4000 2>&1
"lines=" + ($log | Measure-Object).Count
"--- challenge/px related ---"
$log | Select-String -Pattern 'captcha|challenge|perimeterx|px_|pxs|PXS|hold' | Select-Object -Last 20 | ForEach-Object { "  " + $_.Line }
"--- signup http ---"
$log | Select-String -Pattern 'signup' | Select-Object -Last 10 | ForEach-Object { "  " + $_.Line }
"--- chromium console ---"
$log | Select-String -Pattern 'chromium|Console' | Select-Object -Last 10 | ForEach-Object { "  " + $_.Line }
