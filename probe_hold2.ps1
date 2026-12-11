$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input motionevent DOWN 360 229 | Out-Null
Start-Sleep -Milliseconds 100
& $a -s $d shell 'for i in $(seq 1 90); do x=$((360 + (i % 5) - 2)); y=$((229 + (i % 3) - 1)); input motionevent MOVE $x $y; done' | Out-Null
Start-Sleep -Milliseconds 200
& $a -s $d shell input motionevent UP 360 229 | Out-Null
Start-Sleep -Seconds 4
& $a -s $d shell screencap -p /sdcard/r12.png | Out-Null
& $a -s $d pull /sdcard/r12.png 'C:\px-signup\r12.png' | Out-Null
"shot=" + (Get-Item 'C:\px-signup\r12.png').Length
