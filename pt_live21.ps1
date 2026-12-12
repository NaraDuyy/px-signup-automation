$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5597'
(& $a connect $d) | Out-Null
(& $a -s $d shell screencap -p /sdcard/w.png) | Out-Null
(& $a -s $d pull /sdcard/w.png 'C:\px-signup\shots\live21.png') | Out-Null
'live21=' + (Get-Item 'C:\px-signup\shots\live21.png').Length
'log21:' 
(Get-Content 'C:\px-signup\pt20_21.out' -Tail 12) -join "`r`n"
