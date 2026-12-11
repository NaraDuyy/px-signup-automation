'err=' + ((Get-Content 'C:\px-signup\relay_18084_err.out' -Tail 8 -ErrorAction SilentlyContinue) -join ' | ')
'out=' + ((Get-Content 'C:\px-signup\relay_18084.out' -Tail 8 -ErrorAction SilentlyContinue) -join ' | ')
'log=' + ((Get-Content 'C:\px-signup\relay_18084.log' -Tail 6 -ErrorAction SilentlyContinue) -join ' | ')
'alive80-90=' + ((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 18080 -and $_.LocalPort -le 18120 } | ForEach-Object { $_.LocalPort }) -join ',')
