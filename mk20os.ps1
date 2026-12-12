$x = (& schtasks /query /tn px_cycle /xml 2>&1) -join "`r`n"
New-Item -ItemType Directory -Force -Path 'C:\px-signup\q' | Out-Null
$d = $x -replace '(?s)<Command>.*?</Command>', '<Command>C:\Program Files\Python313\python.exe</Command>'
$d = $d -replace '(?s)<Arguments>.*?</Arguments>', '<Arguments>C:\px-signup\ld_inputd.py</Arguments>'
$d = $d -replace '(?s)<ExecutionTimeLimit>.*?</ExecutionTimeLimit>', '<ExecutionTimeLimit>PT8H</ExecutionTimeLimit>'
Set-Content 'C:\px-signup\ldinputd.xml' -Value $d -Encoding Unicode
(& schtasks /delete /tn ldinputd /f 2>&1) | Out-Null
'daemon=' + (((& schtasks /create /tn ldinputd /xml 'C:\px-signup\ldinputd.xml' /f 2>&1) -join ' '))
(& schtasks /run /tn ldinputd 2>&1) | Out-Null
Start-Sleep -Seconds 4
'y=' + (((& schtasks /query /tn ldinputd /fo list 2>&1) -join ' ').Contains('Running'))
$y = $x -replace '(?s)<Command>.*?</Command>', '<Command>powershell.exe</Command>'
$y = $y -replace '(?s)<Arguments>.*?</Arguments>', '<Arguments>-NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run20os.ps1</Arguments>'
$y = $y -replace '(?s)<ExecutionTimeLimit>.*?</ExecutionTimeLimit>', '<ExecutionTimeLimit>PT2H</ExecutionTimeLimit>'
Set-Content 'C:\px-signup\pt20os.xml' -Value $y -Encoding Unicode
(& schtasks /delete /tn pt20os /f 2>&1) | Out-Null
'runner=' + (((& schtasks /create /tn pt20os /xml 'C:\px-signup\pt20os.xml' /f 2>&1) -join ' '))
(& schtasks /run /tn pt20os 2>&1) | Out-Null
Start-Sleep -Seconds 22
'--- spawn ---'
(Get-Content 'C:\px-signup\os_spawn.txt' -Tail 4) -join "`r`n"
'--- daemon log ---'
(Get-Content 'C:\px-signup\ld_inputd.log' -Tail 3 -ErrorAction SilentlyContinue) -join "`r`n"
