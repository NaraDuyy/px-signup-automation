$ErrorActionPreference = 'SilentlyContinue'
# kill old workers: python autojoin + their cmd wrappers
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -match 'run_autojoin' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 1

# every worker was just killed -> its in-flight claim is orphaned; drop unfinalised claims so the
# fresh workers can pick those accounts up immediately (claims of joined_world/auth_fail stay)
& 'C:\Program Files\Python313\python.exe' C:\px-signup\claim_flush.py | Out-Null

# headless launch: Start-Process -WindowStyle Hidden on cmd -> python inherits hidden console,
# adb children also get CREATE_NO_WINDOW (see CNW in autojoin.py)
$bats = @('run_autojoin.bat')
foreach ($i in 1..19) { $bats += ('run_autojoin_w' + $i + '.bat') }
foreach ($b in $bats) {
  Start-Process -FilePath 'cmd.exe' -ArgumentList @('/c', ('C:\px-signup\' + $b)) -WindowStyle Hidden | Out-Null
}
Start-Sleep -Seconds 8
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' }
'workers=' + @($py).Count
