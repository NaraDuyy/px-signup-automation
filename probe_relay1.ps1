$ErrorActionPreference = 'SilentlyContinue'
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c """"C:\Program Files\Python313\python.exe"""" C:\px-signup\relay_aw.py >> C:\px-signup\relay.out 2>&1", 0, False',
  'WScript.Sleep 3000',
  'sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --index 2 >> C:\px-signup\ldlaunch3.out 2>&1", 0, False',
  'WScript.Sleep 3600000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
"--- kill stale ---"
Get-Process dnplayer,dnconsole,Ld9BoxHeadless,LdVBoxHeadless,wscript -ErrorAction SilentlyContinue | ForEach-Object { "  kill " + $_.ProcessName + " " + $_.Id; Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 5
Remove-Item 'C:\px-signup\relay.log' -ErrorAction SilentlyContinue
"--- run task ---"
schtasks /end /tn px_cycle | Out-Null
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 20
"--- relay listener ---"
(netstat -ano | Select-String ':18080') | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' -ErrorAction SilentlyContinue | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
"--- relay out ---"
Get-Content 'C:\px-signup\relay.out' -ErrorAction SilentlyContinue | Select-Object -Last 5 | ForEach-Object { "  " + $_ }
