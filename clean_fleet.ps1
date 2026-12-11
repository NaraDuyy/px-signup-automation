Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'fleet\.ps1|run_batch4|ld_signup\.ps1' } | ForEach-Object { "kill pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_aw\.py' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
Set-Content 'C:\px-signup\fleet.out' -Value '' -Encoding ASCII
"left=" + ((Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'fleet\.ps1|run_batch4|ld_signup\.ps1' } | Measure-Object).Count)
"relays=" + ((Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -ge 18080 -and $_.LocalPort -le 18100 } | Measure-Object).Count)
