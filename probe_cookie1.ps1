$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a root) 2>&1 | ForEach-Object { "  root: " + $_ }
Start-Sleep -Seconds 4
(& $a connect $d) | Out-Null
Start-Sleep -Seconds 2
"id=[" + ((& $a -s $d shell id) -join '') + "]"
"--- app dir ---"
(& $a -s $d shell 'ls /data/data/com.roblox.client 2>&1') | ForEach-Object { "  " + $_ }
"--- cookie files ---"
(& $a -s $d shell 'find /data/data/com.roblox.client -maxdepth 4 -iname "*cookie*" 2>/dev/null') | ForEach-Object { "  " + $_ }
"--- app_webview ---"
(& $a -s $d shell 'ls -la /data/data/com.roblox.client/app_webview 2>/dev/null') | ForEach-Object { "  " + $_ }
"--- pull ---"
Remove-Item 'C:\px-signup\awdata' -Recurse -Force -ErrorAction SilentlyContinue
(& $a -s $d pull /data/data/com.roblox.client/app_webview 'C:\px-signup\awdata' 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
(& $a -s $d pull /data/data/com.roblox.client/files 'C:\px-signup\awdata\files' 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
(& $a -s $d pull /data/data/com.roblox.client/shared_prefs 'C:\px-signup\awdata\shared_prefs' 2>&1) | Select-Object -Last 1 | ForEach-Object { "  " + $_ }
Get-ChildItem 'C:\px-signup\awdata' -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 40 | ForEach-Object { "  " + $_.FullName.Replace('C:\px-signup\awdata\','') + "  " + $_.Length }
