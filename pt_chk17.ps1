$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
'--- idx17 tail ---'
(Get-Content 'C:\px-signup\pt20_17.out' -Tail 6) -join "`r`n"
'--- idx2 tail ---'
(Get-Content 'C:\px-signup\pt20_2.out' -Tail 8) -join "`r`n"
'--- idx18 tail ---'
(Get-Content 'C:\px-signup\pt20_18.out' -Tail 6) -join "`r`n"
$d = '127.0.0.1:' + (5555 + 2 * 17)
(& $a connect $d) | Out-Null
(& $a -s $d shell screencap -p /sdcard/z.png) | Out-Null
(& $a -s $d pull /sdcard/z.png 'C:\px-signup\shots\run17.png') | Out-Null
'run17=' + (Get-Item 'C:\px-signup\shots\run17.png').Length
