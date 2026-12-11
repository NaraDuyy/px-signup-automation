$ErrorActionPreference = 'SilentlyContinue'
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 3
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c start """" ""roblox-player:1+launchmode:signup""", 0, False',
  'WScript.Sleep 40000',
  'sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\dx.ps1 > C:\px-signup\dx2.out 2>&1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
"launch issued, waiting 60s"
Start-Sleep -Seconds 60
"client procs:"
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object { "  pid=" + $_.Id + " session=" + $_.SessionId }
"--- dx2.out ---"
Get-Content 'C:\px-signup\dx2.out'
