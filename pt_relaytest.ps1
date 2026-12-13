$out = 'C:\px-signup\relaytest.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$py = 'C:\Program Files\Python313\python.exe'
$env:PYTHONIOENCODING = 'utf-8'
Start-Sleep -Seconds 1
$p = Start-Process -FilePath $py -ArgumentList 'C:\px-signup\relay_aw.py','--port','18080','--line','1','--up','eu-1.nettify.xyz:8080','--session','t1' -WindowStyle Hidden -PassThru
A ('relay_pid=' + $p.Id)
Start-Sleep -Seconds 4
A ('listen=' + (((netstat -ano | Select-String ':18080' | Select-String 'LISTENING') -join ' ')).Trim())
$r1 = & C:\Windows\System32\curl.exe -s -m 30 -x 'http://127.0.0.1:18080' -w ' code=%{http_code}' https://api.ipify.org 2>&1
A ('ipify=' + ($r1 -join ''))
$r2 = & C:\Windows\System32\curl.exe -s -o NUL -m 30 -x 'http://127.0.0.1:18080' -w 'code=%{http_code}' https://www.roblox.com 2>&1
A ('roblox=' + ($r2 -join ''))
$vu = 'https://auth.roblox.com/v1/usernames/validate?username=ldtest1239&birthday=2005-02-02T00:00:00.000Z'
$r3 = & C:\Windows\System32\curl.exe -s -o NUL -m 30 -x 'http://127.0.0.1:18080' -w 'code=%{http_code}' $vu 2>&1
A ('validate=' + ($r3 -join ''))
A ('--- relay tail ---')
A (((Get-Content 'C:\px-signup\relay_18080.log' -Tail 12) | ForEach-Object { $_ -replace '(https?://)[^@ ]*@', '$1***:***@' }) -join "`r`n")
(Get-Content $out -Raw)
