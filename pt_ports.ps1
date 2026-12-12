$listen = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 18080 -and $_.LocalPort -le 18120 } | Sort-Object LocalPort
'listen_count=' + $listen.Count
'ports=' + (($listen | ForEach-Object { $_.LocalPort }) -join ',')
'py=' + ((Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'relay_aw\.py' } | ForEach-Object { ([regex]::Match($_.CommandLine, '--port\s+(\d+)')).Groups[1].Value }) -join ',')
'18112_listen=' + ((Get-NetTCPConnection -LocalPort 18112 -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count)
