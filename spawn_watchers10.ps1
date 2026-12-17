$ErrorActionPreference = 'SilentlyContinue'
# kill old workers: python autojoin + their cmd wrappers
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -match 'run_autojoin' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 1

# headless launch: Start-Process -WindowStyle Hidden on cmd -> python inherits hidden console,
# adb children also get CREATE_NO_WINDOW (see CNW in autojoin.py)
$bats = 'run_autojoin.bat','run_autojoin_w1.bat','run_autojoin_w2.bat','run_autojoin_w3.bat','run_autojoin_w4.bat','run_autojoin_w5.bat','run_autojoin_w6.bat','run_autojoin_w7.bat','run_autojoin_w8.bat','run_autojoin_w9.bat'
foreach ($b in $bats) {
  Start-Process -FilePath 'cmd.exe' -ArgumentList @('/c', ('C:\px-signup\' + $b)) -WindowStyle Hidden | Out-Null
}
Start-Sleep -Seconds 6
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' }
'workers=' + @($py).Count
