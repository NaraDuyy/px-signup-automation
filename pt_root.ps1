$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
(& $a connect $d) | Out-Null
'id=' + ((& $a -s $d shell id) -join ' ')
(& $a -s $d root) | Out-Null
Start-Sleep -Seconds 3
(& $a connect $d) | Out-Null
'id2=' + ((& $a -s $d shell id) -join ' ')
$t = (& $a -s $d shell "ls /data/data/com.roblox.client/app_webview 2>&1") -join ' '
'ls=' + $t
