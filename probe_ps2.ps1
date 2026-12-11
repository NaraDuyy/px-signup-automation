$ErrorActionPreference = 'SilentlyContinue'
Remove-Item 'C:\px-signup\t_ps2.txt','C:\px-signup\pxrun2.out' -ErrorAction SilentlyContinue
$lines = @(
  'Set fso = CreateObject("Scripting.FileSystemObject")',
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c powershell -NoProfile -Command ""Get-Date"" > C:\px-signup\t_ps2.txt 2>&1", 0, False',
  'sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode v:testpaste > C:\px-signup\pxrun2.out 2>&1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $lines -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 20
"t_ps2 exists=" + (Test-Path 'C:\px-signup\t_ps2.txt')
if (Test-Path 'C:\px-signup\t_ps2.txt') { "  " + ((Get-Content 'C:\px-signup\t_ps2.txt') -join ' | ') }
"pxrun2 exists=" + (Test-Path 'C:\px-signup\pxrun2.out')
if (Test-Path 'C:\px-signup\pxrun2.out') { "  size=" + (Get-Item 'C:\px-signup\pxrun2.out').Length; Get-Content 'C:\px-signup\pxrun2.out' -Tail 8 }
"powershell procs=" + ((Get-Process powershell -ErrorAction SilentlyContinue) | Measure-Object).Count
