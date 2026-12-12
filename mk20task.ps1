$x = (& schtasks /query /tn px_cycle /xml 2>&1) -join "`r`n"
$x = $x -replace '(?s)<Command>.*?</Command>', '<Command>powershell.exe</Command>'
$x = $x -replace '(?s)<Arguments>.*?</Arguments>', '<Arguments>-NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run20t.ps1</Arguments>'
$x = $x -replace '(?s)<ExecutionTimeLimit>.*?</ExecutionTimeLimit>', '<ExecutionTimeLimit>PT2H</ExecutionTimeLimit>'
Set-Content 'C:\px-signup\pt20.xml' -Value $x -Encoding Unicode
'xml_len=' + $x.Length
(& schtasks /delete /tn pt20 /f 2>&1) | Out-Null
(& schtasks /create /tn pt20 /xml 'C:\px-signup\pt20.xml' /f 2>&1) -join ' '
(& schtasks /run /tn pt20 2>&1) -join ' '
Start-Sleep -Seconds 25
'started=' + (Get-Date -Format 'HH:mm:ss')
Get-Content 'C:\px-signup\pt20_spawn.txt' -Tail 4
