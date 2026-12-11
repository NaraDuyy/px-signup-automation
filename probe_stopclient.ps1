$ErrorActionPreference = 'SilentlyContinue'
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript,powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } | Stop-Process -Force
Start-Sleep -Seconds 2
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
$lines = @(
  'Set fso = CreateObject("Scripting.FileSystemObject")',
  'm = Trim(fso.OpenTextFile("C:\px-signup\mode.txt", 1).ReadAll)',
  'fso.OpenTextFile("C:\px-signup\vbs_marker.txt", 8, True).WriteLine Now & " mode=" & m',
  'CreateObject("WScript.Shell").Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode " & m & " >> C:\px-signup\pxrun.out 2>&1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $lines -Encoding ASCII
"player_beta_running=" + ((Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue) | Measure-Object).Count
"wscript_running=" + ((Get-Process wscript -ErrorAction SilentlyContinue) | Measure-Object).Count
"runner_vbs_restored=" + (Test-Path 'C:\px-signup\px_cycle.vbs')
