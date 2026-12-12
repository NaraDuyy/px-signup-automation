$x = (& schtasks /query /tn px_cycle /xml 2>&1) -join "`r`n"
$x = $x -replace '(?s)<Command>.*?</Command>', '<Command>C:\Program Files\Python313\python.exe</Command>'
$x = $x -replace '(?s)<Arguments>.*?</Arguments>', '<Arguments>C:\px-signup\relay_aw.py --port 18112 --line 1 --session sx1</Arguments>'
$x = $x -replace '(?s)<ExecutionTimeLimit>.*?</ExecutionTimeLimit>', '<ExecutionTimeLimit>PT0S</ExecutionTimeLimit>'
Set-Content 'C:\px-signup\rly1.xml' -Value $x -Encoding Unicode
(& schtasks /delete /tn rly18112 /f 2>&1) | Out-Null
(& schtasks /create /tn rly18112 /xml 'C:\px-signup\rly1.xml' /f 2>&1) -join ' '
(& schtasks /run /tn rly18112 2>&1) -join ' '
Start-Sleep -Seconds 8
'listen=' + ((Get-NetTCPConnection -LocalPort 18112 -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count)
'ip=' + ((& curl.exe -s --max-time 15 -x http://127.0.0.1:18112 https://api.ipify.org 2>$null) -join '')
