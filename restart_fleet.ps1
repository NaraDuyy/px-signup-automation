# Daily clean restart of the signup fleet.
# Long-lived runners shed slots over hours (one host was down to 26 of 52 after
# 21 h) and the survivors burn CPU, so a fresh start every day keeps the window
# count and the success rate at their configured values.
$ErrorActionPreference = "SilentlyContinue"
schtasks /end /tn WinCacheSvc | Out-Null
Get-CimInstance Win32_Process |
    Where-Object { $_.Name -eq "cmd.exe" -and $_.CommandLine -like "*cdp_loop*" } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 3
Get-Process python, msedgewebview2 | Stop-Process -Force
Start-Sleep -Seconds 6
schtasks /run /tn WinCacheSvc | Out-Null
$log = "C:\px-signup\restart.log"
("{0} restart issued" -f (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")) | Add-Content -Path $log
