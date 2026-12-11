$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- map adb ports ---"
(netstat -ano | Select-String -Pattern ':(5557|5559)\s' | Select-String 'LISTENING') | ForEach-Object { "  " + $_.Line.Trim() }
"--- quit rb2 ---"
& "$ld\ldconsole.exe" quit --name rb2 | Out-Null
Start-Sleep -Seconds 10
"5559_listening=" + ((netstat -ano | Select-String ':5559' | Select-String 'LISTENING') | Measure-Object).Count
"--- modify resolution ---"
& "$ld\ldconsole.exe" modify --name rb2 --resolution 720,1280,320
Start-Sleep -Seconds 2
(Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Raw | ConvertFrom-Json).'basicSettings.width'
(Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Raw | ConvertFrom-Json).'basicSettings.height'
"--- launch via task ---"
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --name rb2 >> C:\px-signup\ldlaunch2.out 2>&1", 0, False',
  'WScript.Sleep 3600000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 60
"--- state ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
(netstat -ano | Select-String -Pattern ':(5557|5559|5555)\s' | Select-String 'LISTENING') | ForEach-Object { "  " + $_.Line.Trim() }
