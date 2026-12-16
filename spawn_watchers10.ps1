$ErrorActionPreference = 'SilentlyContinue'
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' } | ForEach-Object { 'killed ' + $_.ProcessId; Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 1
$bats = 'run_autojoin.bat','run_autojoin_w1.bat','run_autojoin_w2.bat','run_autojoin_w3.bat','run_autojoin_w4.bat','run_autojoin_w5.bat','run_autojoin_w6.bat','run_autojoin_w7.bat','run_autojoin_w8.bat','run_autojoin_w9.bat'
foreach ($b in $bats) {
  $c = 'cmd.exe /c C:\px-signup\' + $b
  $r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
  $b + ' rc=' + $r.ReturnValue + ' pid=' + $r.ProcessId
}
Start-Sleep -Seconds 6
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' }
'workers=' + @($py).Count
