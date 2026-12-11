$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript,dnplayer,dnconsole,LdVBoxHeadless,VBoxHeadless,adb -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 6
"after kill: dnplayer=" + ((Get-Process dnplayer -ErrorAction SilentlyContinue) | Measure-Object).Count
Remove-Item 'C:\px-signup\ldlaunch.out' -ErrorAction SilentlyContinue
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 55
"--- ldlaunch.out ---"
Get-Content 'C:\px-signup\ldlaunch.out'
"--- list2 ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- procs ---"
Get-Process dnplayer,LdVBoxHeadless -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id + " sess=" + $_.SessionId }
