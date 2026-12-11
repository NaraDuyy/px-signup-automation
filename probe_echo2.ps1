$ErrorActionPreference = 'SilentlyContinue'
$lines = @(
  'Set fso = CreateObject("Scripting.FileSystemObject")',
  'Set sh = CreateObject("WScript.Shell")',
  'fso.OpenTextFile("C:\px-signup\marker2.txt", 8, True).WriteLine Now & " start"',
  'sh.Run "cmd /c echo hello > C:\px-signup\t_echo.txt", 0, False',
  'fso.OpenTextFile("C:\px-signup\marker2.txt", 8, True).WriteLine Now & " launched cmd"'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $lines -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 10
"marker2:"
Get-Content 'C:\px-signup\marker2.txt' -Tail 4
"t_echo_exists=" + (Test-Path 'C:\px-signup\t_echo.txt')
if (Test-Path 'C:\px-signup\t_echo.txt') { "  content=" + (Get-Content 'C:\px-signup\t_echo.txt') }
"task_status:"
(schtasks /query /tn px_cycle /v /fo list | Select-String -Pattern 'Status|Last Result') | ForEach-Object { $_.Line.Trim() }
