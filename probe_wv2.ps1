$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
Start-Sleep -Seconds 12
(& $a -s $d shell screencap -p /sdcard/r5x.png) | Out-Null
(& $a -s $d pull /sdcard/r5x.png 'C:\px-signup\r5x.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r5x.png').Length
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d logcat -d -t 600) | Select-String -Pattern 'challenge|Challenge|captcha|signup|onPageStarted|onReceivedError|FATAL|AndroidRuntime' | Select-Object -Last 10 | ForEach-Object { "  " + $_.Line.Substring(0, [Math]::Min(185, $_.Line.Length)) }
"--- relay ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 6 | ForEach-Object { "  " + $_ }
