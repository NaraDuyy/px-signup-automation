$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\hold_mouse.ps1 >> C:\px-signup\hold_mouse.out 2>&1", 0, False',
  'WScript.Sleep 120000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 25
"--- log ---"
Get-Content 'C:\px-signup\hold_mouse.log' -ErrorAction SilentlyContinue
"--- out ---"
Get-Content 'C:\px-signup\hold_mouse.out' -ErrorAction SilentlyContinue | Select-Object -Last 5
