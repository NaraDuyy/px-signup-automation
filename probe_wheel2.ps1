$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
for ($i = 1; $i -le 9; $i++) {
    (& $a -s $d shell input swipe 960 150 960 550 400) | Out-Null
    Start-Sleep -Milliseconds 700
}
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/k3.png) | Out-Null
(& $a -s $d pull /sdcard/k3.png 'C:\px-signup\k3.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\k3.png').Length
