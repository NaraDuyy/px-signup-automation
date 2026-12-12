$x = (& schtasks /query /tn px_cycle /xml 2>&1) -join "`r`n"
$x = $x -replace '(?s)<Command>.*?</Command>', '<Command>C:\Program Files\Python313\python.exe</Command>'
$x = $x -replace '(?s)<Arguments>.*?</Arguments>', '<Arguments>C:\px-signup\ld_input.py</Arguments>'
$x = $x -replace '(?s)<ExecutionTimeLimit>.*?</ExecutionTimeLimit>', '<ExecutionTimeLimit>PT10M</ExecutionTimeLimit>'
Set-Content 'C:\px-signup\ldinput.xml' -Value $x -Encoding Unicode
(& schtasks /delete /tn ldinput /f 2>&1) | Out-Null
'create=' + (((& schtasks /create /tn ldinput /xml 'C:\px-signup\ldinput.xml' /f 2>&1) -join ' '))
Set-Content 'C:\px-signup\input_cmd.txt' '{"op":"list"}' -Encoding ASCII
Remove-Item 'C:\px-signup\input_res.txt' -ErrorAction SilentlyContinue
(& schtasks /run /tn ldinput 2>&1) | Out-Null
Start-Sleep -Seconds 8
'--- res ---'
(Get-Content 'C:\px-signup\input_res.txt' -Raw -ErrorAction SilentlyContinue)
