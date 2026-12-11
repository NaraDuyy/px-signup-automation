$ErrorActionPreference = 'SilentlyContinue'
$lines = @(
  'Set fso = CreateObject("Scripting.FileSystemObject")',
  'Set sh = CreateObject("WScript.Shell")',
  'm = Trim(fso.OpenTextFile("C:\px-signup\mode.txt", 1).ReadAll)',
  'fso.OpenTextFile("C:\px-signup\vbs_marker.txt", 8, True).WriteLine Now & " mode=" & m',
  'sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode " & m & " >> C:\px-signup\pxrun.out 2>&1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $lines -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Start-Sleep -Seconds 2
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 1
Set-Content -Path 'C:\px-signup\mode.txt' -Value 'shot' -NoNewline -Encoding ASCII
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 12
"task:"
(schtasks /query /tn px_cycle /v /fo list | Select-String -Pattern 'Status|Last Result|Last Run Time') | ForEach-Object { $_.Line.Trim() }
"pxrun mtime=" + (Get-Item 'C:\px-signup\pxrun.out').LastWriteTime.ToString('HH:mm:ss') + " now=" + (Get-Date).ToString('HH:mm:ss')
Get-Content 'C:\px-signup\pxrun.out' -Tail 6
"newest png:"
Get-ChildItem 'C:\px-signup\*.png' | Sort-Object LastWriteTime -Descending | Select-Object -First 2 |
  ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
