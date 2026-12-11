$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- dnplayer windows ---"
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "  pid=" + $_.Id + " sess=" + $_.SessionId + " title=[" + $_.MainWindowTitle + "] hwnd=" + $_.MainWindowHandle }
"--- locks ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian1' -Recurse -Include '*.lock','*.lck','*.vbox-prev' -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.FullName }
"--- try default instance ---"
& "$ld\ldconsole.exe" launch --index 0 | Out-Null
Start-Sleep -Seconds 40
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- leidian0 log tail ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian0\Logs\VBox.log' -Tail 8
"--- rb1 vm dir ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian1' -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name + " " + $_.Length }
