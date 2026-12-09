$ErrorActionPreference = "Continue"
# 1. stop the batch loop first, or it restarts the runner we are about to kill
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" |
    Where-Object { $_.CommandLine -match 'cdp_loop\.bat' } |
    ForEach-Object { Write-Output ("stop loop " + $_.ProcessId); Stop-Process -Id $_.ProcessId -Force }
# 2. runner + every host/driver it owns
Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -match 'run_cdp_live\.py|webview2_host\.py|stealth_driver\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 4
$left = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -match 'run_cdp_live\.py|webview2_host\.py' }).Count
Write-Output ("left=" + $left)
# 3. fresh loop, detached from this ssh session
Start-Process -FilePath "cmd.exe" -ArgumentList '/c', 'C:\px-signup\cdp_loop.bat' `
    -WorkingDirectory 'C:\px-signup' -WindowStyle Hidden
Start-Sleep -Seconds 8
$new = Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -match 'run_cdp_live\.py' } | Select-Object -First 1
if ($new) { Write-Output ("runner pid=" + $new.ProcessId) } else { Write-Output "runner NOT started" }
