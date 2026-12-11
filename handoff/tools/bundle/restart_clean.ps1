$ErrorActionPreference = 'SilentlyContinue'
schtasks /end /tn WinCacheSvc | Out-Null
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" |
    Where-Object { $_.CommandLine -like '*cdp_loop*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Stop-Process -Name python -Force -ErrorAction SilentlyContinue
Stop-Process -Name msedgewebview2 -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 8
"leftover_python=" + (Get-Process python).Count + " leftover_wv2=" + (Get-Process msedgewebview2).Count
schtasks /run /tn WinCacheSvc | Out-Null
Start-Sleep -Seconds 6
"after_start_python=" + (Get-Process python).Count
