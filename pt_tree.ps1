$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
(& $a connect $d) | Out-Null
'--- pulled tree ---'
Get-ChildItem 'C:\px-signup\awdata' -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 25 | ForEach-Object { $_.FullName.Replace('C:\px-signup\awdata', '') + ' ' + $_.Length }
'--- device paths ---'
(& $a -s $d shell ls -la /data/data/com.roblox.client/app_webview) -join "`r`n"
(& $a -s $d shell ls /data/data/com.roblox.client/app_webview/Default) -join ' '
'--- cookie files ---'
(& $a -s $d shell "find /data/data/com.roblox.client -name 'Cookies*' 2>/dev/null") -join ' '
