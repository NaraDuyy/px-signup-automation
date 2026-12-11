$p = Get-Process -Id 27544 -ErrorAction SilentlyContinue
if ($p) { 'proc=ALIVE cpu=' + [math]::Round($p.CPU, 1) } else { 'proc=DEAD' }
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $adm connect 127.0.0.1:5619 2>&1 | Out-Null
'liveshot: ' + (((& $adm -s 127.0.0.1:5619 shell screencap -p /sdcard/live.png 2>&1) -join ' '))
& $adm -s 127.0.0.1:5619 pull /sdcard/live.png 'C:\px-signup\shots\live.png' 2>&1 | Out-Null
if (Test-Path 'C:\px-signup\shots\live.png') { 'live_bytes=' + (Get-Item 'C:\px-signup\shots\live.png').Length }
'top: ' + (((& $adm -s 127.0.0.1:5619 shell "dumpsys activity activities | grep -m1 mResumedActivity" 2>&1) -join ' '))
