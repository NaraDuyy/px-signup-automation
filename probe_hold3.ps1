$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell input tap 43 68 | Out-Null
Start-Sleep -Seconds 3
& $a -s $d shell screencap -p /sdcard/r13.png | Out-Null
& $a -s $d pull /sdcard/r13.png 'C:\px-signup\r13.png' | Out-Null
"form_shot=" + (Get-Item 'C:\px-signup\r13.png').Length
& $a -s $d shell input tap 360 774 | Out-Null
Start-Sleep -Seconds 8
& $a -s $d shell screencap -p /sdcard/r14a.png | Out-Null
& $a -s $d pull /sdcard/r14a.png 'C:\px-signup\r14a.png' | Out-Null
"challenge_shot=" + (Get-Item 'C:\px-signup\r14a.png').Length
& $a -s $d shell input motionevent DOWN 360 229 | Out-Null
& $a -s $d shell 'for i in $(seq 1 55); do x=$((360 + (i % 5) - 2)); y=$((229 + (i % 3) - 1)); input motionevent MOVE $x $y; done' | Out-Null
& $a -s $d shell input motionevent UP 360 229 | Out-Null
Start-Sleep -Seconds 6
& $a -s $d shell screencap -p /sdcard/r14.png | Out-Null
& $a -s $d pull /sdcard/r14.png 'C:\px-signup\r14.png' | Out-Null
"final_shot=" + (Get-Item 'C:\px-signup\r14.png').Length
