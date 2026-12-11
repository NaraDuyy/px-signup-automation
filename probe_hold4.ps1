$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input motionevent DOWN 360 229 | Out-Null
& $a -s $d shell 'for i in $(seq 1 45); do x=$((360 + (i % 5) - 2)); y=$((229 + (i % 3) - 1)); input motionevent MOVE $x $y; done' | Out-Null
& $a -s $d shell screencap -p /sdcard/mid.png | Out-Null
& $a -s $d pull /sdcard/mid.png 'C:\px-signup\mid.png' | Out-Null
"mid=" + (Get-Item 'C:\px-signup\mid.png').Length
& $a -s $d shell 'for i in $(seq 1 110); do x=$((360 + (i % 5) - 2)); y=$((229 + (i % 3) - 1)); input motionevent MOVE $x $y; done' | Out-Null
& $a -s $d shell input motionevent UP 360 229 | Out-Null
Start-Sleep -Seconds 6
& $a -s $d shell screencap -p /sdcard/r15.png | Out-Null
& $a -s $d pull /sdcard/r15.png 'C:\px-signup\r15.png' | Out-Null
"after=" + (Get-Item 'C:\px-signup\r15.png').Length
