Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'rot_one' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; 'killed ' + $_.ProcessId }
& schtasks /end /tn rot10 2>&1 | Out-Null
$seeds = @{ '5559'=0; '5563'=27; '5565'=55; '5567'=82; '5569'=110; '5571'=137; '5573'=165 }
foreach ($k in $seeds.Keys) { ('{"idx": ' + $seeds[$k] + '}') | Out-File ('C:\px-signup\vpn\rot_' + $k + '.json') -Encoding ascii }
'seeded'
