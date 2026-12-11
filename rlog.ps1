$p = 'C:\px-signup\relay_18080.log'
"--- start lines ---"
Get-Content $p | Where-Object { $_ -like '###*' } | Select-Object -Last 4
"--- listen lines ---"
Get-Content $p | Where-Object { $_ -like '*LISTEN*' } | Select-Object -Last 3
"--- last 6 ---"
Get-Content $p -Tail 6
"--- procs ---"
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_aw' } | ForEach-Object { "pid=$($_.ProcessId) $($_.CommandLine)" }
