$ErrorActionPreference = 'SilentlyContinue'
"--- newer adb? ---"
foreach ($p in 'C:\platform-tools\adb.exe', 'C:\Android\platform-tools\adb.exe', 'C:\Users\ADMIN\AppData\Local\Android\Sdk\platform-tools\adb.exe') {
    if (Test-Path $p) { "  found $p  version=" + ((& $p version) | Select-Object -First 1) }
}
"--- 18080 ---"
(netstat -ano | Select-String '18080') | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
"--- python procs ---"
Get-Process python -ErrorAction SilentlyContinue | ForEach-Object { "  python pid=" + $_.Id }
"--- relay.out ---"
Get-Content 'C:\px-signup\relay.out' -ErrorAction SilentlyContinue | Select-Object -Last 6 | ForEach-Object { "  " + $_ }
"--- restart instance 2 (clean) ---"
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
(& $lc quit --index 2) 2>&1 | ForEach-Object { "  quit: " + $_ }
Start-Sleep -Seconds 8
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c """"C:\Program Files\Python313\python.exe"""" C:\px-signup\relay_aw.py >> C:\px-signup\relay.out 2>&1", 0, False',
  'WScript.Sleep 2500',
  'sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --index 2 >> C:\px-signup\ldlaunch4.out 2>&1", 0, False',
  'WScript.Sleep 3600000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
Get-Process wscript -ErrorAction SilentlyContinue | ForEach-Object { "  kill wscript " + $_.Id; Stop-Process -Id $_.Id -Force }
schtasks /end /tn px_cycle | Out-Null
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 25
"--- after restart ---"
(netstat -ano | Select-String '18080') | Select-Object -First 2 | ForEach-Object { "  " + $_.Line.Trim() }
(& $lc list2) | Where-Object { $_ -match '^2,' } | ForEach-Object { "  " + $_ }
(netstat -ano | Select-String ':55[0-9][0-9]\s') | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
