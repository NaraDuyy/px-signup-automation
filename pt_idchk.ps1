$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
(& $a connect $d) | Out-Null
Start-Sleep -Seconds 2
'id=' + ((& $a -s $d shell id) -join ' ')
'ls=' + ((& $a -s $d shell "ls /data/data/com.roblox.client/app_webview 2>&1") -join ' ')
