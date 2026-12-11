$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
Remove-Item 'C:\px-signup\ldlaunch.out' -ErrorAction SilentlyContinue
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --name rb1 >> C:\px-signup\ldlaunch.out 2>&1", 0, False',
  'WScript.Sleep 3600000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 35
"--- ldlaunch.out ---"
Get-Content 'C:\px-signup\ldlaunch.out'
"--- list2 ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- dnplayer procs ---"
Get-Process dnplayer,LdVBoxHeadless,VBoxHeadless -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id + " sess=" + $_.SessionId }
"--- vm log tail ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian1\Logs\VBox.log' -Tail 14
