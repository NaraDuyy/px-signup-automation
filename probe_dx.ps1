$ErrorActionPreference = 'SilentlyContinue'
$dx = @'
$ErrorActionPreference = "Continue"
Add-Type -Path "C:\px-signup\ui3.dll"
"session=" + (Get-Process -Id $PID).SessionId
$ps = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
foreach ($p in $ps) { "proc pid=" + $p.Id + " hwnd=" + $p.MainWindowHandle + " title=[" + $p.MainWindowTitle + "]" }
foreach ($p in $ps) { "FindWindowByProcess(" + $p.Id + ")=" + [UI3]::FindWindowByProcess($p.Id) }
"byclass WINDOWSCLIENT=" + [UI3]::FindWindowByClass("WINDOWSCLIENT")
"byname Roblox=" + [UI3]::FindWindowByName("Roblox")
$h = 0
foreach ($p in $ps) { $h = [UI3]::FindWindowByProcess($p.Id); if ($h -ne 0) { break } }
"chosen=" + $h
if ($h -ne 0) { "activate=" + [UI3]::ActivateHandle([IntPtr]$h) }
'@
Set-Content -Path 'C:\px-signup\dx.ps1' -Value $dx -Encoding ASCII
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\dx.ps1 > C:\px-signup\dx.out 2>&1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 12
"--- dx.out ---"
Get-Content 'C:\px-signup\dx.out'
