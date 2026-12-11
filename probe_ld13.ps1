$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --name rb1", 0, False',
  'WScript.Sleep 3600000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 40
"--- list2 ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- task state ---"
(schtasks /query /tn px_cycle /v /fo list | Select-String -Pattern 'Status|Last Result') | ForEach-Object { $_.Line.Trim() }
